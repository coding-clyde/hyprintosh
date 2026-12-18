#!/usr/bin/env python3
"""Pruebas del indexador de búsqueda de Hyprintosh (scripts/hyprintosh-index.py).

Ejecutar:  python3 tests/search_index_test.py [-v]

Genera su propio corpus (txt, md, html, docx, odt, xlsx, pptx, pdf, binario, archivos ocultos,
node_modules) y ejecuta el indexador como proceso real. Con HYPRINTOSH_TEST_DIR=/ruta se usa esa
carpeta y no se borra (sirve para inspeccionar el índice y los archivos generados).
"""
import datetime
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "..", "scripts", "hyprintosh-index.py")
PY = sys.executable


# ----------------------------------------------------------------- generadores de corpus

def make_docx(paragraphs, header=None):
    def para(t):
        return "<w:p><w:r><w:t>%s</w:t></w:r></w:p>" % t
    body = "".join(para(p) for p in paragraphs)
    doc = ('<?xml version="1.0" encoding="UTF-8"?>'
           '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>'
           + body + "</w:body></w:document>")
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        z.writestr("[Content_Types].xml", "<?xml version='1.0'?><Types/>")
        z.writestr("word/document.xml", doc)
        if header:
            z.writestr("word/header1.xml",
                       '<?xml version="1.0"?><w:hdr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
                       + para(header) + "</w:hdr>")
    return buf.getvalue()


def make_odt(paragraphs):
    body = "".join('<text:p text:style-name="P1">%s</text:p>' % p for p in paragraphs)
    content = ('<?xml version="1.0" encoding="UTF-8"?>'
               '<office:document-content xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" '
               'xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0">'
               '<office:body><office:text>' + body + '</office:text></office:body></office:document-content>')
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        z.writestr("mimetype", "application/vnd.oasis.opendocument.text")
        z.writestr("content.xml", content)
    return buf.getvalue()


def make_xlsx(shared, sheet_name, inline):
    sst = "".join("<si><t>%s</t></si>" % s for s in shared)
    sheet = ('<?xml version="1.0"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
             '<sheetData><row r="1"><c r="A1" t="s"><v>0</v></c></row>'
             '<row r="2"><c r="A2" t="inlineStr"><is><t>%s</t></is></c><c r="B2"><v>42</v></c></row>'
             '</sheetData></worksheet>' % inline)
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        z.writestr("xl/workbook.xml",
                   '<?xml version="1.0"?><workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
                   '<sheets><sheet name="%s" sheetId="1"/></sheets></workbook>' % sheet_name)
        z.writestr("xl/sharedStrings.xml",
                   '<?xml version="1.0"?><sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
                   + sst + "</sst>")
        z.writestr("xl/worksheets/sheet1.xml", sheet)
    return buf.getvalue()


def make_pptx(slide_texts):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        for i, t in enumerate(slide_texts, 1):
            z.writestr("ppt/slides/slide%d.xml" % i,
                       '<?xml version="1.0"?><p:sld xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" '
                       'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"><p:cSld><p:spTree>'
                       '<a:p><a:r><a:t>%s</a:t></a:r></a:p></p:spTree></p:cSld></p:sld>' % t)
    return buf.getvalue()


def make_pdf(text):
    """PDF mínimo con una línea de texto (Helvetica) y tabla xref correcta."""
    stream = ("BT /F1 12 Tf 20 100 Td (%s) Tj ET" % text).encode("latin-1")
    objs = [
        b"<< /Type /Catalog /Pages 2 0 R >>",
        b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 144] /Contents 4 0 R "
        b"/Resources << /Font << /F1 5 0 R >> >> >>",
        b"<< /Length %d >>\nstream\n" % len(stream) + stream + b"\nendstream",
        b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    ]
    out = bytearray(b"%PDF-1.4\n")
    offsets = []
    for i, body in enumerate(objs, 1):
        offsets.append(len(out))
        out += b"%d 0 obj\n" % i + body + b"\nendobj\n"
    xref = len(out)
    out += b"xref\n0 %d\n0000000000 65535 f \n" % (len(objs) + 1)
    for off in offsets:
        out += b"%010d 00000 n \n" % off
    out += b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (len(objs) + 1, xref)
    return bytes(out)


def write(path, data, mtime=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    mode = "wb" if isinstance(data, bytes) else "w"
    with open(path, mode, **({} if mode == "wb" else {"encoding": "utf-8"})) as f:
        f.write(data)
    if mtime is not None:
        ts = datetime.datetime(*mtime).timestamp()
        os.utime(path, (ts, ts))
    return path


def build_corpus(base):
    """Crea el corpus de prueba y devuelve la lista de archivos que deben indexarse."""
    files = []
    f = lambda rel, data, mt=(2025, 6, 15, 12, 0): files.append(write(os.path.join(base, rel), data, mt))

    f("notas/nota_cafe.txt", "Recordar comprar café y azúcar para la reunión del martes.")
    f("docs/Facturación_2025.md", "# Facturación 2025\n\nEl presupuesto anual del año fiscal incluye el contrato de mantenimiento.",
      (2024, 3, 10, 9, 0))
    f("docs/presupuesto_borrador.txt", "presupuesto borrador sin revisar")
    f("docs/informe.docx", make_docx(["El presupuesto definitivo quedó aprobado en el consejo."],
                                     header="Documento confidencial de Hyprintosh"), (2025, 6, 1, 8, 30))
    f("docs/contrato.odt", make_odt(["Cláusula novena: plazo de entrega de la obra."]))
    f("hojas/datos.xlsx", make_xlsx(["Dividendos trimestrales"], "Resumen_Q3", "ingresos brutos"))
    f("diapos/plan.pptx", make_pptx(["Lanzamiento de la campaña primavera"]))
    f("docs/manual.pdf", make_pdf("manual de instalacion del sistema"))
    f("web/index.html", "<html><head><style>p{color:red}</style><script>var x='escondido';</script></head>"
                        "<body><p>Bienvenida al portal</p></body></html>")
    f("notas/etiqueta.txt", "texto fin <script>alert(1)</script> fin de linea")
    # No deben indexarse por contenido:
    f("docs/binario.txt", b"\x00\x01\x02 datos binarios")
    f("docs/.oculto.txt", "secretoficticio")
    f("proyecto/node_modules/paquete.js", "nodeword")  # carpeta excluida (node_modules)
    return files


# ----------------------------------------------------------------- ejecución del indexador

class Indexer:
    def __init__(self, db, env=None):
        self.db = db
        self.env = env

    def run(self, *args, check=True):
        cmd = [PY, SCRIPT, "--db", self.db] + list(args)
        r = subprocess.run(cmd, capture_output=True, text=True, env=self.env, timeout=120)
        if check and r.returncode != 0:
            raise AssertionError("indexador falló (%d): %s" % (r.returncode, r.stderr))
        return r

    def index(self, roots, *extra):
        r = self.run("index", *(sum((["--root", x] for x in roots), [])), *extra)
        events = [json.loads(line) for line in r.stdout.splitlines() if line.strip()]
        done = [e for e in events if e.get("event") == "done"]
        if not done:
            raise AssertionError("sin evento done: " + r.stdout)
        return done[-1]

    def query(self, text, limit=30):
        r = self.run("query", text, "--limit", str(limit))
        return json.loads(r.stdout)

    def names(self, text):
        q = self.query(text)
        self_ok = q.get("ok")
        assert self_ok, q
        return sorted(h["name"] for h in q["results"])

    def status(self):
        return json.loads(self.run("status").stdout)


# ----------------------------------------------------------------- pruebas de contenido

class ContentTest(unittest.TestCase):
    """Corpus fijo, indexado una sola vez para toda la clase."""

    @classmethod
    def setUpClass(cls):
        cls.keep = os.environ.get("HYPRINTOSH_TEST_DIR")
        cls.tmp = cls.keep or tempfile.mkdtemp(prefix="hyprintosh-search-")
        os.makedirs(cls.tmp, exist_ok=True)
        cls.corpus = os.path.join(cls.tmp, "corpus")
        if os.path.isdir(cls.corpus):
            shutil.rmtree(cls.corpus)
        cls.files = build_corpus(cls.corpus)
        cls.idx = Indexer(os.path.join(cls.tmp, "content.db"))
        cls.first = cls.idx.index([cls.corpus])
        cls.has_pdftotext = shutil.which("pdftotext") is not None

    @classmethod
    def tearDownClass(cls):
        if not cls.keep:
            shutil.rmtree(cls.tmp, ignore_errors=True)

    def find(self, query, expected):
        got = self.idx.names(query)
        self.assertEqual(got, sorted(expected), "consulta %r" % query)

    def test_primera_indexacion_cuenta_archivos(self):
        # Ocultos y node_modules no se recorren; el binario y el PDF (sin pdftotext) entran igualmente por nombre.
        walked = [f for f in self.files
                  if not os.path.basename(f).startswith(".") and "node_modules" not in f]
        self.assertEqual(self.first["added"], len(walked))
        self.assertEqual(self.first["updated"], 0)
        self.assertEqual(self.first["errors"], 1, "solo el binario es ilegible")
        if not self.has_pdftotext:
            self.assertIn("sin pdftotext", self.first["notes"])

    def test_tildes_son_opcionales(self):
        self.find("cafe", ["nota_cafe.txt"])
        self.find("CAFÉ", ["nota_cafe.txt"])
        self.find("reunion", ["nota_cafe.txt"])
        self.find("azucar", ["nota_cafe.txt"])

    def test_nombre_con_tilde_se_encuentra_sin_tilde(self):
        self.find("facturacion", ["Facturación_2025.md"])

    def test_ene_y_a_con_tilde(self):
        self.find("ano fiscal", ["Facturación_2025.md"])  # "año" en el cuerpo

    def test_frase_exacta(self):
        self.find('"año fiscal"', ["Facturación_2025.md"])
        self.find('"fiscal año"', [])

    def test_todas_las_palabras_deben_aparecer(self):
        self.find("presupuesto definitivo", ["informe.docx"])
        self.find("presupuesto contrato", ["Facturación_2025.md"])

    def test_exclusion_con_menos(self):
        self.find("presupuesto -borrador", ["Facturación_2025.md", "informe.docx"])

    def test_prefijo_explicito_y_automatico(self):
        self.find("presupu*", ["Facturación_2025.md", "informe.docx", "presupuesto_borrador.txt"])
        self.find("presupu", ["Facturación_2025.md", "informe.docx", "presupuesto_borrador.txt"])

    def test_docx_cuerpo_y_cabecera(self):
        self.find("definitivo", ["informe.docx"])
        self.find("confidencial", ["informe.docx"])

    def test_odt(self):
        self.find("clausula novena", ["contrato.odt"])

    def test_xlsx_cadenas_compartidas_nombre_de_hoja_y_en_linea(self):
        self.find("dividendos", ["datos.xlsx"])
        self.find("resumen", ["datos.xlsx"])  # nombre de la hoja
        self.find("brutos", ["datos.xlsx"])   # cadena en línea

    def test_pptx(self):
        self.find("primavera", ["plan.pptx"])

    @unittest.skipUnless(shutil.which("pdftotext"), "requiere pdftotext (poppler)")
    def test_pdf_con_pdftotext(self):
        self.find("instalacion", ["manual.pdf"])

    def test_html_sin_scripts_ni_estilos(self):
        self.find("portal", ["index.html"])
        self.find("escondido", [])  # texto dentro de <script>
        self.find("color", [])      # texto dentro de <style>

    def test_ocultos_y_node_modules_fuera(self):
        self.find("secretoficticio", [])
        self.find("nodeword", [])

    def test_binario_solo_por_nombre(self):
        self.find("binarios", [])   # el texto del archivo no se indexa
        self.find("binario", ["binario.txt"])

    def test_nombre_con_guion_bajo_se_separa(self):
        self.find("borrador", ["presupuesto_borrador.txt"])

    def test_filtro_tipo(self):
        self.find("presupuesto tipo:docx", ["informe.docx"])
        self.find("presupuesto tipo:word", ["informe.docx"])
        self.find("clausula tipo:word", ["contrato.odt"])
        self.find("dividendos tipo:hoja", ["datos.xlsx"])
        self.find("dividendos tipo:texto", [])
        self.find("presupuesto tipo:documento", ["Facturación_2025.md", "informe.docx", "presupuesto_borrador.txt"])

    @unittest.skipUnless(shutil.which("pdftotext"), "requiere pdftotext (poppler)")
    def test_filtro_tipo_pdf(self):
        self.find("tipo:pdf instalacion", ["manual.pdf"])
        self.find("tipo:pdf presupuesto", [])

    def test_filtro_en_carpeta(self):
        self.find("cafe en:notas", ["nota_cafe.txt"])
        self.find("presupuesto en:notas", [])
        self.find("presupuesto en:docs", ["Facturación_2025.md", "informe.docx", "presupuesto_borrador.txt"])

    def test_filtros_de_fecha(self):
        # Facturación: 2024-03-10; informe.docx: 2025-06-01; el resto: 2025-06-15.
        self.find("presupuesto antes:2025-01", ["Facturación_2025.md"])
        self.find("presupuesto antes:2025", ["Facturación_2025.md"])
        self.find("presupuesto despues:2025-01", ["informe.docx", "presupuesto_borrador.txt"])
        self.find("presupuesto despues:2025-06", ["informe.docx", "presupuesto_borrador.txt"])
        self.find("presupuesto despues:2025-06-02", ["presupuesto_borrador.txt"])
        self.find("presupuesto despues:2025-06 antes:2026", ["informe.docx", "presupuesto_borrador.txt"])

    def test_filtro_tipo_sin_texto(self):
        names = self.idx.names("tipo:odt")
        self.assertEqual(names, ["contrato.odt"])

    def test_fragmentos_escapados(self):
        q = self.idx.query("linea")
        self.assertTrue(q["ok"])
        self.assertEqual(len(q["results"]), 1)
        hit = q["results"][0]
        self.assertIn("<b>", hit["snippetHtml"])
        self.assertNotIn("<script>", hit["snippetHtml"], "el HTML del contenido debe escaparse")
        self.assertIn("&lt;script&gt;", hit["snippetHtml"])

    def test_consultas_raras_no_fallan(self):
        for raw in ['"', 'OR', 'NEAR(a b)', 'a:b', '*', '-', '"sin cerrar', 'tipo:', 'en:', 'antes:basura',
                    "' OR 1=1 --", "(((", "AND NOT"]:
            q = self.idx.query(raw)
            self.assertTrue(q["ok"], "consulta %r devolvió %r" % (raw, q))

    def test_consulta_vacia_no_lista_todo(self):
        q = self.idx.query("")
        self.assertTrue(q["ok"])
        self.assertEqual(q["results"], [])

    def test_estado(self):
        st = self.idx.status()
        self.assertTrue(st["indexed"])
        self.assertEqual(st["files"], self.first["added"])
        self.assertIn("docx", st["byExt"])
        self.assertEqual(st["pdftotext"], self.has_pdftotext)
        self.assertEqual(st["roots"], [os.path.abspath(self.corpus)])

    def test_reindexar_sin_cambios_no_toca_nada(self):
        again = self.idx.index([self.corpus])
        self.assertEqual(again["added"], 0)
        self.assertEqual(again["updated"], 0)
        self.assertEqual(again["removed"], 0)
        self.assertEqual(again["unchanged"], self.first["added"])
        self.find("presupuesto definitivo", ["informe.docx"])  # sin duplicados


# ----------------------------------------------------------------- cambios, borrados y límites

class MutationTest(unittest.TestCase):
    """Cada prueba tiene su propio corpus e índice."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="hyprintosh-mut-")
        self.root = os.path.join(self.tmp, "root")
        self.db = os.path.join(self.tmp, "mut.db")
        self.idx = Indexer(self.db)
        write(os.path.join(self.root, "a.txt"), "alfa beta")
        write(os.path.join(self.root, "b.txt"), "gamma")
        self.first = self.idx.index([self.root])

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def test_primera_pasada(self):
        self.assertEqual(self.first["added"], 2)
        self.assertEqual(self.idx.names("alfa"), ["a.txt"])

    def test_sin_cambios_no_reindexa(self):
        r = self.idx.index([self.root])
        self.assertEqual((r["added"], r["updated"], r["unchanged"]), (0, 0, 2))

    def test_modificado_se_actualiza(self):
        write(os.path.join(self.root, "a.txt"), "delta epsilon zeta")  # cambia tamaño y mtime
        r = self.idx.index([self.root])
        self.assertEqual(r["updated"], 1)
        self.assertEqual(self.idx.names("alfa"), [])
        self.assertEqual(self.idx.names("epsilon"), ["a.txt"])

    def test_borrado_sale_del_indice(self):
        os.remove(os.path.join(self.root, "b.txt"))
        r = self.idx.index([self.root])
        self.assertEqual(r["removed"], 1)
        self.assertEqual(self.idx.names("gamma"), [])
        self.assertEqual(self.idx.status()["files"], 1)

    def test_nuevo_archivo_se_anade(self):
        write(os.path.join(self.root, "sub", "c.md"), "omega")
        r = self.idx.index([self.root])
        self.assertEqual(r["added"], 1)
        self.assertEqual(self.idx.names("omega"), ["c.md"])

    def test_reindexado_completo_no_duplica(self):
        self.idx.index([self.root], "--full")
        self.assertEqual(self.idx.names("alfa"), ["a.txt"])
        self.assertEqual(self.idx.status()["files"], 2)

    def test_carpeta_quitada_de_las_raices_sale_del_indice(self):
        other = os.path.join(self.tmp, "otra")
        write(os.path.join(other, "d.txt"), "rho")
        self.idx.index([self.root, other])
        self.assertEqual(self.idx.names("rho"), ["d.txt"])
        r = self.idx.index([self.root])
        self.assertEqual(r["removed"], 1)
        self.assertEqual(self.idx.names("rho"), [])

    def test_archivo_grande_solo_nombre(self):
        write(os.path.join(self.root, "grande.txt"), "x" * 4096 + " palabraoculta")
        r = self.idx.index([self.root], "--max-mb", "0.001")
        self.assertEqual(r["skipped_large"], 1)
        self.assertEqual(self.idx.names("palabraoculta"), [])
        self.assertEqual(self.idx.names("grande"), ["grande.txt"])

    def test_sin_pdftotext_pdf_solo_por_nombre(self):
        write(os.path.join(self.root, "informe.pdf"), make_pdf("texto oculto del pdf"))
        empty_bin = os.path.join(self.tmp, "vacio")
        os.makedirs(empty_bin)
        env = dict(os.environ, PATH=empty_bin)  # sin pdftotext en el PATH
        idx = Indexer(os.path.join(self.tmp, "nopdf.db"), env=env)
        r = idx.index([self.root])
        self.assertIn("sin pdftotext", r["notes"])
        self.assertEqual(idx.names("informe"), ["informe.pdf"])
        self.assertEqual(idx.names("oculto"), [])

    def test_borrar_indice(self):
        out = self.idx.run("clear").stdout
        self.assertTrue(json.loads(out)["cleared"])
        q = self.idx.query("alfa")
        self.assertFalse(q["ok"])
        self.assertIn("Aún no hay índice", q["error"])
        self.assertFalse(self.idx.status()["indexed"])

    def test_sin_raices_falla_con_mensaje(self):
        r = self.idx.run("index", check=False)
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("--root", r.stdout)


if __name__ == "__main__":
    unittest.main(verbosity=2)
