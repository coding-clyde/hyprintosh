#!/usr/bin/env python3
"""Indexador de contenido de Hyprintosh (búsqueda inteligente).

SQLite FTS5 con tokenizador unicode61 sin diacríticos (tildes opcionales), ranking bm25 y snippets.
Solo biblioteca estándar; pdftotext es opcional (sin él los PDF se indexan solo por nombre).

Uso:
  hyprintosh-index.py index  --root DIR [--root DIR ...] [--full] [--max-mb N]
  hyprintosh-index.py query  "texto tipo:pdf en:informes antes:2025-06" [--limit N]
  hyprintosh-index.py status
  hyprintosh-index.py clear
Todas las órdenes aceptan --db RUTA. La salida es JSON (index emite una línea JSON por evento).
"""
import argparse
import datetime
import html
import html.parser
import io
import json
import os
import re
import shutil
import sqlite3
import subprocess
import sys
import time
import zipfile
import xml.etree.ElementTree as ET

VERSION = "1"  # sube este valor si cambian los extractores: fuerza reindexado completo

TEXT_EXTS = {
    "txt", "md", "markdown", "rst", "org", "csv", "tsv", "json", "yaml", "yml", "toml", "ini", "conf", "cfg",
    "log", "tex", "py", "js", "mjs", "ts", "qml", "lua", "sh", "bash", "zsh", "c", "h", "cpp", "hpp", "rs",
    "go", "java", "kt", "rb", "php", "css", "sql", "xml", "svg", "desktop", "service",
}
HTML_EXTS = {"html", "htm", "xhtml"}
ZIP_EXTS = {"docx", "pptx", "xlsx", "odt", "ods", "odp"}
ALL_EXTS = TEXT_EXTS | HTML_EXTS | ZIP_EXTS | {"pdf"}

SKIP_DIRS = {"node_modules", "__pycache__", "venv", ".venv", "site-packages", "target", "build", "dist", "vendor"}
MAX_BODY_CHARS = 1_000_000
MAX_TEXT_BYTES = 4 * 1024 * 1024
MAX_ZIP_PART = 40 * 1024 * 1024

TYPE_ALIASES = {
    "pdf": {"pdf"},
    "word": {"docx", "odt"},
    "documento": {"docx", "odt", "pdf", "md", "txt", "rst", "tex"},
    "doc": {"docx", "odt"},
    "texto": {"txt", "md", "markdown", "rst", "org"},
    "nota": {"md", "txt", "org"},
    "hoja": {"xlsx", "ods", "csv", "tsv"},
    "excel": {"xlsx", "ods", "csv", "tsv"},
    "presentacion": {"pptx", "odp"},
    "presentación": {"pptx", "odp"},
    "codigo": {"py", "js", "mjs", "ts", "qml", "lua", "sh", "bash", "zsh", "c", "h", "cpp", "hpp", "rs", "go", "java", "kt", "rb", "php", "css", "sql"},
    "código": {"py", "js", "mjs", "ts", "qml", "lua", "sh", "bash", "zsh", "c", "h", "cpp", "hpp", "rs", "go", "java", "kt", "rb", "php", "css", "sql"},
    "web": {"html", "htm", "xhtml"},
}


def default_db():
    base = os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache")
    return os.path.join(base, "hyprintosh", "index.db")


def connect(path, create=True):
    if create:
        os.makedirs(os.path.dirname(path), exist_ok=True)
    elif not os.path.exists(path):
        return None
    db = sqlite3.connect(path, timeout=10)
    db.row_factory = sqlite3.Row
    try:
        db.execute("PRAGMA journal_mode=WAL")
    except sqlite3.DatabaseError:
        pass
    return db


def check_fts5(db):
    try:
        db.execute("CREATE VIRTUAL TABLE IF NOT EXISTS temp._fts_probe USING fts5(x)")
        db.execute("DROP TABLE temp._fts_probe")
        return True
    except sqlite3.OperationalError:
        return False


def init_schema(db):
    db.executescript(
        """
        CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT);
        CREATE TABLE IF NOT EXISTS files (
            id INTEGER PRIMARY KEY, path TEXT UNIQUE NOT NULL, name TEXT, ext TEXT,
            mtime REAL, size INTEGER, indexed INTEGER, note TEXT);
        CREATE VIRTUAL TABLE IF NOT EXISTS fts USING fts5(
            name, body, tokenize='unicode61 remove_diacritics 2', prefix='2 3');
        """
    )


def meta_get(db, k, default=None):
    r = db.execute("SELECT v FROM meta WHERE k=?", (k,)).fetchone()
    return r["v"] if r else default


def meta_set(db, k, v):
    db.execute("INSERT INTO meta(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v", (k, str(v)))


# ---------------------------------------------------------------- extractores

def read_text_file(path):
    with open(path, "rb") as f:
        data = f.read(MAX_TEXT_BYTES)
    if b"\x00" in data[:4096]:
        raise ValueError("binario")
    return data.decode("utf-8", errors="replace")


class _Strip(html.parser.HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.out, self.skip = [], 0

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style"):
            self.skip += 1

    def handle_endtag(self, tag):
        if tag in ("script", "style") and self.skip:
            self.skip -= 1
        elif tag in ("p", "div", "br", "li", "h1", "h2", "h3", "h4", "tr"):
            self.out.append("\n")

    def handle_data(self, data):
        if not self.skip:
            self.out.append(data)


def extract_html(path):
    p = _Strip()
    p.feed(read_text_file(path))
    return "".join(p.out)


def _local(tag):
    return tag.rsplit("}", 1)[-1]


def _zip_part(zf, name):
    info = zf.getinfo(name)
    if info.file_size > MAX_ZIP_PART:
        raise ValueError("parte demasiado grande")
    with zf.open(info) as f:
        return f.read(MAX_ZIP_PART + 1)


def _xml_text(data, para_tags, text_tags=None):
    """Concatena texto con salto de línea al cerrar los elementos de párrafo."""
    out = []
    for event, el in ET.iterparse(io.BytesIO(data), events=("start", "end")):
        t = _local(el.tag)
        if event == "end":
            if text_tags is None or t in text_tags:
                if el.text:
                    out.append(el.text)
            if t in para_tags:
                out.append("\n")
            el.clear()
    return "".join(out)


def extract_zip(path, ext):
    with zipfile.ZipFile(path) as zf:
        names = zf.namelist()
        parts = []
        if ext == "docx":
            parts.append(_xml_text(_zip_part(zf, "word/document.xml"), {"p"}, {"t"}))
            for n in names:
                if re.match(r"word/(header|footer|footnotes|endnotes)\d*\.xml$", n):
                    parts.append(_xml_text(_zip_part(zf, n), {"p"}, {"t"}))
        elif ext == "pptx":
            slides = sorted((n for n in names if re.match(r"ppt/slides/slide\d+\.xml$", n)),
                            key=lambda n: int(re.findall(r"\d+", n)[-1]))
            for n in slides:
                parts.append(_xml_text(_zip_part(zf, n), {"p"}, {"t"}))
        elif ext == "xlsx":
            if "xl/sharedStrings.xml" in names:
                parts.append(_xml_text(_zip_part(zf, "xl/sharedStrings.xml"), {"si"}, {"t"}))
            if "xl/workbook.xml" in names:
                root = ET.fromstring(_zip_part(zf, "xl/workbook.xml"))
                parts.append("\n".join(e.attrib.get("name", "") for e in root.iter() if _local(e.tag) == "sheet"))
            for n in names:
                if re.match(r"xl/worksheets/sheet\d+\.xml$", n):  # cadenas en línea y números
                    parts.append(_inline_cells(_zip_part(zf, n)))
        else:  # odt, ods, odp
            parts.append(_odf_text(_zip_part(zf, "content.xml")))
        return "\n".join(p for p in parts if p)


def _inline_cells(data):
    """Texto de las cadenas en línea (<is><t>) de una hoja de cálculo."""
    out, in_is = [], 0
    for event, el in ET.iterparse(io.BytesIO(data), events=("start", "end")):
        t = _local(el.tag)
        if event == "start":
            if t == "is":
                in_is += 1
        else:
            if t == "t" and in_is and el.text:
                out.append(el.text)
            elif t == "is":
                in_is -= 1
                out.append(" ")
            elif t == "row":
                out.append("\n")
                el.clear()
    return "".join(out)


def _odf_text(data):
    out = []

    def walk(el):
        t = _local(el.tag)
        if t == "s":
            out.append(" ")
        elif t == "tab":
            out.append(" ")
        elif t == "line-break":
            out.append("\n")
        if el.text and t not in ("body",):
            out.append(el.text)
        for c in el:
            walk(c)
            if c.tail:
                out.append(c.tail)
        if t in ("p", "h", "table-row"):
            out.append("\n")

    walk(ET.fromstring(data))
    return "".join(out)


def extract_pdf(path):
    exe = shutil.which("pdftotext")
    if not exe:
        raise LookupError("sin pdftotext")
    r = subprocess.run([exe, "-q", "-enc", "UTF-8", "--", path, "-"], capture_output=True, timeout=45)
    if r.returncode != 0:
        raise ValueError("pdftotext falló")
    return r.stdout.decode("utf-8", errors="replace")


def extract(path, ext):
    if ext in TEXT_EXTS:
        return read_text_file(path)
    if ext in HTML_EXTS:
        return extract_html(path)
    if ext in ZIP_EXTS:
        return extract_zip(path, ext)
    if ext == "pdf":
        return extract_pdf(path)
    raise ValueError("tipo no admitido")


# ------------------------------------------------------------------ indexado

def walk_files(roots):
    for root in roots:
        root = os.path.abspath(os.path.expanduser(root))
        if not os.path.isdir(root):
            continue
        for dirpath, dirnames, filenames in os.walk(root, followlinks=False):
            dirnames[:] = sorted(d for d in dirnames if not d.startswith(".") and d not in SKIP_DIRS)
            for fn in sorted(filenames):
                if fn.startswith(".") or fn.endswith("~"):
                    continue
                ext = fn.rsplit(".", 1)[-1].lower() if "." in fn else ""
                if ext in ALL_EXTS:
                    yield os.path.join(dirpath, fn), fn, ext


def under_roots(path, roots):
    return any(path == r or path.startswith(r.rstrip("/") + "/") for r in roots)


def cmd_index(args):
    db = connect(args.db)
    if not check_fts5(db):
        print(json.dumps({"event": "error", "error": "Este SQLite no incluye FTS5"}))
        return 2
    init_schema(db)
    roots = [os.path.abspath(os.path.expanduser(r)) for r in args.root]
    if not roots:
        print(json.dumps({"event": "error", "error": "Indica al menos una carpeta con --root"}))
        return 2
    full = args.full or meta_get(db, "version") != VERSION
    if full:
        db.execute("DELETE FROM fts")
        db.execute("DELETE FROM files")
    max_bytes = int(args.max_mb * 1024 * 1024)
    t0 = time.time()
    seen, added, updated, unchanged, errors, skipped = set(), 0, 0, 0, 0, 0
    notes = {}
    n = 0
    for path, name, ext in walk_files(roots):
        n += 1
        try:
            st = os.stat(path)
        except OSError:
            errors += 1
            continue
        seen.add(path)
        row = db.execute("SELECT id, mtime, size FROM files WHERE path=?", (path,)).fetchone()
        if row and abs(row["mtime"] - st.st_mtime) < 1e-6 and row["size"] == st.st_size:
            unchanged += 1
            continue
        body, indexed, note = "", 1, None
        if st.st_size > max_bytes:
            indexed, note = 0, "demasiado grande"
            skipped += 1
        else:
            try:
                body = extract(path, ext)[:MAX_BODY_CHARS]
            except LookupError as e:
                note = str(e)
                notes[note] = notes.get(note, 0) + 1
            except Exception as e:  # archivo ilegible o corrupto: se indexa solo el nombre
                note = "ilegible: " + type(e).__name__
                errors += 1
        if row:
            db.execute("UPDATE files SET name=?, ext=?, mtime=?, size=?, indexed=?, note=? WHERE id=?",
                       (name, ext, st.st_mtime, st.st_size, indexed, note, row["id"]))
            fid = row["id"]
            db.execute("DELETE FROM fts WHERE rowid=?", (fid,))
            updated += 1
        else:
            cur = db.execute("INSERT INTO files(path,name,ext,mtime,size,indexed,note) VALUES(?,?,?,?,?,?,?)",
                             (path, name, ext, st.st_mtime, st.st_size, indexed, note))
            fid = cur.lastrowid
            added += 1
        db.execute("INSERT INTO fts(rowid,name,body) VALUES(?,?,?)", (fid, name.replace("_", " ").replace(".", " "), body))
        if (added + updated) % 100 == 0:
            db.commit()
            print(json.dumps({"event": "progress", "scanned": n, "added": added, "updated": updated}), flush=True)
    # Borrados y carpetas que ya no se indexan
    removed = 0
    for r in db.execute("SELECT id, path FROM files").fetchall():
        if r["path"] not in seen or not under_roots(r["path"], roots):
            db.execute("DELETE FROM fts WHERE rowid=?", (r["id"],))
            db.execute("DELETE FROM files WHERE id=?", (r["id"],))
            removed += 1
    meta_set(db, "version", VERSION)
    meta_set(db, "last_run", int(time.time()))
    meta_set(db, "roots", json.dumps(roots))
    db.commit()
    print(json.dumps({"event": "done", "scanned": n, "added": added, "updated": updated, "unchanged": unchanged,
                      "removed": removed, "errors": errors, "skipped_large": skipped, "notes": notes,
                      "seconds": round(time.time() - t0, 2)}), flush=True)
    return 0


# ------------------------------------------------------------------ consulta

FILTER_KEYS = {
    "tipo": "type", "type": "type",
    "en": "in", "in": "in",
    "antes": "before", "before": "before",
    "despues": "after", "después": "after", "after": "after",
}


def parse_date(s, end):
    """'2025', '2025-06' o '2025-06-15' -> epoch (inicio, o fin si end)."""
    m = re.fullmatch(r"(\d{4})(?:-(\d{1,2}))?(?:-(\d{1,2}))?", s.strip())
    if not m:
        return None
    y, mo, d = int(m.group(1)), m.group(2), m.group(3)
    try:
        if d:
            start = datetime.datetime(y, int(mo), int(d))
            stop = start + datetime.timedelta(days=1)
        elif mo:
            start = datetime.datetime(y, int(mo), 1)
            stop = datetime.datetime(y + (int(mo) == 12), int(mo) % 12 + 1, 1)
        else:
            start, stop = datetime.datetime(y, 1, 1), datetime.datetime(y + 1, 1, 1)
    except ValueError:
        return None
    return (stop if end else start).timestamp()


def parse_query(q):
    """Devuelve (terminos, negativos, filtros). término = (texto, es_frase, prefijo)."""
    toks = re.findall(r'-?(?:\w+:)?"[^"]*"|\S+', q)
    terms, negs, filt = [], [], {"type": [], "in": [], "before": None, "after": None}
    for tok in toks:
        neg = tok.startswith("-") and len(tok) > 1
        t = tok[1:] if neg else tok
        m = re.fullmatch(r'(\w+):(.*)', t, re.S)
        if m and m.group(1).lower() in FILTER_KEYS and not neg:
            key, val = FILTER_KEYS[m.group(1).lower()], m.group(2).strip('"')
            if not val:
                continue
            if key == "type":
                filt["type"].append(val.lower())
            elif key == "in":
                filt["in"].append(val)
            elif key == "before":
                ts = parse_date(val, end=False)
                filt["before"] = ts if ts is not None else filt["before"]
            else:
                ts = parse_date(val, end=False)  # inclusivo desde el inicio del periodo
                filt["after"] = ts if ts is not None else filt["after"]
            continue
        if t.startswith('"') and t.endswith('"') and len(t) >= 2:
            text, phrase, prefix = t[1:-1], True, False
        else:
            prefix = t.endswith("*")
            text, phrase = t.rstrip("*"), False
        words = re.findall(r"\w+", text)
        if not words:
            continue
        item = (" ".join(words), phrase, prefix)
        (negs if neg else terms).append(item)
    return terms, negs, filt


def fts_expr(terms, negs, auto_prefix=True):
    def one(item, last=False):
        text, phrase, prefix = item
        if phrase:
            return '"%s"' % text
        parts = text.split()
        return " ".join('"%s"%s' % (w, "*" if (prefix or (auto_prefix and last)) and i == len(parts) - 1 else "")
                        for i, w in enumerate(parts))

    pos = [one(t, last=(i == len(terms) - 1)) for i, t in enumerate(terms)]
    expr = " ".join(pos)
    if negs and pos:
        expr = "(" + expr + ") NOT (" + " OR ".join(one(n) for n in negs) + ")"
    return expr


def cmd_query(args):
    db = connect(args.db, create=False)
    if db is None:
        print(json.dumps({"ok": False, "error": "Aún no hay índice", "results": []}))
        return 0
    terms, negs, filt = parse_query(args.query)
    where, params = [], []
    if filt["type"]:
        exts = set()
        for t in filt["type"]:
            exts |= TYPE_ALIASES.get(t, {t})
        where.append("f.ext IN (%s)" % ",".join("?" * len(exts)))
        params += sorted(exts)
    for folder in filt["in"]:
        where.append("instr(lower(f.path), lower(?)) > 0")
        params.append("/" + folder.strip("/") + "/" if not folder.startswith("/") else folder.rstrip("/") + "/")
    if filt["before"] is not None:
        where.append("f.mtime < ?")
        params.append(filt["before"])
    if filt["after"] is not None:
        where.append("f.mtime >= ?")
        params.append(filt["after"])
    clause = (" AND " + " AND ".join(where)) if where else ""
    rows = []
    try:
        if terms:
            expr = fts_expr(terms, negs)
            sql = ("SELECT f.path, f.name, f.ext, f.mtime, f.size, "
                   "snippet(fts, 1, char(2), char(3), '…', 14) AS snip, "
                   "snippet(fts, 0, char(2), char(3), '…', 8) AS nsnip, bm25(fts, 8.0, 1.0) AS rank "
                   "FROM fts JOIN files f ON f.id = fts.rowid WHERE fts MATCH ?" + clause +
                   " ORDER BY rank LIMIT ?")
            try:
                rows = db.execute(sql, [expr] + params + [args.limit]).fetchall()
            except sqlite3.OperationalError:
                safe = " ".join('"%s"' % w for w in re.findall(r"\w+", args.query))
                rows = db.execute(sql, [safe] + params + [args.limit]).fetchall() if safe else []
        elif where:
            sql = ("SELECT f.path, f.name, f.ext, f.mtime, f.size, '' AS snip, '' AS nsnip, 0.0 AS rank "
                   "FROM files f WHERE 1=1" + clause + " ORDER BY f.mtime DESC LIMIT ?")
            rows = db.execute(sql, params + [args.limit]).fetchall()
    except sqlite3.DatabaseError as e:
        print(json.dumps({"ok": False, "error": str(e), "results": []}))
        return 0
    results = []
    for r in rows:
        snip = r["snip"] if r["snip"].replace("\x02", "").replace("\x03", "").strip() else r["nsnip"]
        plain = re.sub(r"\s+", " ", snip.replace("\x02", "").replace("\x03", "")).strip()
        rich = re.sub(r"\s+", " ", html.escape(snip)).replace("\x02", "<b>").replace("\x03", "</b>").strip()
        results.append({"path": r["path"], "name": r["name"], "ext": r["ext"], "mtime": int(r["mtime"]),
                        "size": r["size"], "snippet": plain, "snippetHtml": rich, "score": round(-r["rank"], 4)})
    print(json.dumps({"ok": True, "query": args.query, "results": results}, ensure_ascii=False))
    return 0


def cmd_status(args):
    db = connect(args.db, create=False)
    out = {"fts5": True, "pdftotext": bool(shutil.which("pdftotext")), "db": args.db, "indexed": False}
    if db is None:
        print(json.dumps(out))
        return 0
    try:
        out["fts5"] = check_fts5(db)
        out["indexed"] = True
        out["files"] = db.execute("SELECT count(*) c FROM files").fetchone()["c"]
        out["withText"] = db.execute("SELECT count(*) c FROM files WHERE indexed=1 AND note IS NULL").fetchone()["c"]
        out["lastRun"] = int(meta_get(db, "last_run", 0))
        out["roots"] = json.loads(meta_get(db, "roots", "[]"))
        out["byExt"] = {r["ext"]: r["c"] for r in db.execute("SELECT ext, count(*) c FROM files GROUP BY ext ORDER BY c DESC")}
        out["sizeBytes"] = os.path.getsize(args.db)
    except sqlite3.DatabaseError as e:
        out["error"] = str(e)
    print(json.dumps(out, ensure_ascii=False))
    return 0


def cmd_clear(args):
    removed = False
    for suffix in ("", "-wal", "-shm"):
        try:
            os.remove(args.db + suffix)
            removed = True
        except FileNotFoundError:
            pass
    print(json.dumps({"cleared": removed}))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--db", default=default_db())
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("index")
    p.add_argument("--root", action="append", default=[])
    p.add_argument("--full", action="store_true")
    p.add_argument("--max-mb", type=float, default=25)
    p.set_defaults(fn=cmd_index)
    p = sub.add_parser("query")
    p.add_argument("query")
    p.add_argument("--limit", type=int, default=30)
    p.set_defaults(fn=cmd_query)
    sub.add_parser("status").set_defaults(fn=cmd_status)
    sub.add_parser("clear").set_defaults(fn=cmd_clear)
    args = ap.parse_args(argv)
    args.db = os.path.abspath(os.path.expanduser(args.db))
    return args.fn(args)


if __name__ == "__main__":
    sys.exit(main())
