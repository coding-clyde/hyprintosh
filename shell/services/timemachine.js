.pragma library

// Time Machine: lógica pura (nombres, retención, validación, argumentos de rsync, analizadores).
// Todo lo que ejecuta comandos devuelve listas argv: nada pasa por una shell con texto del usuario.

var BASE = "hyprintosh-backup";
var STAMP_RE = /^(\d{4})-(\d{2})-(\d{2})_(\d{2})(\d{2})(\d{2})$/;

// Patrones de rsync: los que llevan "/" se anclan a la raíz de la copia, por eso van con "**/".
// Por defecto solo cachés y papeleras; Descargas y bibliotecas de juegos se respaldan salvo que el usuario las excluya.
var DEFAULT_EXCLUDES = [
    ".cache", "node_modules", "**/.local/share/Trash", "**/.var/app/*/cache", "**/.npm/_cacache",
    "*.tmp", ".thumbnails"
];
var DEFAULT_RETENTION = { hourly: 24, daily: 14, weekly: 8, monthly: 12 };
var UNSUPPORTED_FS = ["vfat", "exfat", "ntfs", "ntfs3", "fuseblk", "msdos", "iso9660", "squashfs"];

function pad(n, w) { var s = String(n); while (s.length < (w || 2)) s = "0" + s; return s; }

function stamp(d) {
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) + "_" +
           pad(d.getHours()) + pad(d.getMinutes()) + pad(d.getSeconds());
}

function parseStamp(name) {
    var m = STAMP_RE.exec(name);
    if (!m) return null;
    var d = new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +m[6]);
    // Rechaza fechas imposibles (p. ej. 2025-02-30) que Date normaliza en silencio.
    return d.getFullYear() === +m[1] && d.getMonth() === +m[2] - 1 && d.getDate() === +m[3] ? d : null;
}

function isStamp(name) { return parseStamp(name) !== null; }

// ---- rutas ----
function normalize(p) {
    var out = [];
    String(p).split("/").forEach(function (seg) {
        if (seg === "" || seg === ".") return;
        if (seg === "..") out.pop(); else out.push(seg);
    });
    return "/" + out.join("/");
}

function isInside(child, parent) {
    var c = normalize(child), p = normalize(parent);
    return p === "/" ? true : (c === p || c.indexOf(p + "/") === 0);
}

function snapshotRoot(dest) { return normalize(dest) + "/" + BASE; }
function snapshotPath(dest, name) { return snapshotRoot(dest) + "/" + name; }

// Ruta original -> ruta dentro de una instantánea (se conserva la ruta absoluta: --relative).
function pathInSnapshot(dest, name, original) { return snapshotPath(dest, name) + normalize(original); }

// ---- comprobaciones previas ----
function probeScript() {
    return [
        'd="$1"; shift',
        'echo "##REAL"; realpath -m -- "$d"; for p in "$@"; do realpath -m -- "$p"; done',
        'echo "##DF"; df -P -B1 -- "$d" 2>/dev/null | tail -n +2',
        'echo "##FS"; findmnt -n -o FSTYPE,TARGET --target "$d" 2>/dev/null',
        'echo "##SNAPS"; ls -1A -- "$d/' + BASE + '" 2>/dev/null',
        'echo "##LATEST"; readlink -f -- "$d/' + BASE + '/latest" 2>/dev/null; true'
    ].join("\n");
}

// argv de la sonda: sh -c SCRIPT sh DEST SRC...
function probeArgv(dest, sources) { return ["sh", "-c", probeScript(), "sh", dest].concat(sources); }

function sections(text) {
    var out = {}, cur = null;
    text.split("\n").forEach(function (l) {
        if (l.indexOf("##") === 0) { cur = l.slice(2).trim(); out[cur] = []; }
        else if (cur !== null && l.trim() !== "") out[cur].push(l);
    });
    return out;
}

function parseProbe(text, nSources) {
    var s = sections(text), real = s.REAL || [];
    var df = (s.DF && s.DF[0] ? s.DF[0].trim().split(/\s+/) : []);
    var fs = (s.FS && s.FS[0] ? s.FS[0].trim().split(/\s+/) : []);
    return {
        dest: real[0] || "",
        sources: real.slice(1, 1 + nSources),
        availBytes: df.length >= 4 ? parseInt(df[3]) : NaN,
        fstype: fs[0] || "",
        mountTarget: fs[1] || "",
        snapshots: (s.SNAPS || []).filter(isStamp).sort(),
        inProgress: (s.SNAPS || []).indexOf(".inprogress") >= 0,
        latest: s.LATEST && s.LATEST[0] ? s.LATEST[0].split("/").pop() : ""
    };
}

// cfg: { dest, sources[], requireMount, minFreeBytes }; probe: parseProbe(...)
function preflight(cfg, probe) {
    var errors = [], warnings = [];
    if (!cfg.dest || cfg.dest.charAt(0) !== "/") errors.push("El destino debe ser una ruta absoluta.");
    if (!cfg.sources || cfg.sources.length === 0) errors.push("No hay carpetas de origen.");
    (cfg.sources || []).forEach(function (s) { if (!s || s.charAt(0) !== "/") errors.push("Origen no válido: " + s); });
    if (errors.length) return { ok: false, errors: errors, warnings: warnings };

    var dest = probe.dest || normalize(cfg.dest);
    var srcs = probe.sources.length === cfg.sources.length ? probe.sources : cfg.sources.map(normalize);
    srcs.forEach(function (s) {
        // El destino dentro del origen haría que la copia se copiase a sí misma.
        if (isInside(dest, s)) errors.push("El destino (" + dest + ") está dentro del origen (" + s + ").");
        // Un origen dentro del destino copiaría el propio almacén de copias.
        if (isInside(s, snapshotRoot(dest))) errors.push("El origen " + s + " está dentro del almacén de copias.");
    });
    if (UNSUPPORTED_FS.indexOf(probe.fstype) >= 0)
        errors.push("El sistema de archivos del destino (" + probe.fstype + ") no admite enlaces duros ni permisos: usa ext4, btrfs o xfs.");
    if (cfg.requireMount && (probe.mountTarget === "/" || probe.mountTarget === ""))
        errors.push("El destino no es un disco montado aparte (está en el disco del sistema). ¿Está conectado el disco externo?");
    if (isNaN(probe.availBytes)) warnings.push("No se pudo leer el espacio libre.");
    else if (probe.availBytes < (cfg.minFreeBytes || 0))
        errors.push("Espacio libre insuficiente: " + gib(probe.availBytes) + " (mínimo " + gib(cfg.minFreeBytes) + ").");
    return { ok: errors.length === 0, errors: errors, warnings: warnings };
}

function gib(b) { return (b / 1073741824).toFixed(1) + " GiB"; }

// ---- rsync ----
// Estructura de una instantánea: <destino>/hyprintosh-backup/<sello>/<ruta absoluta del origen>/...
function backupArgv(cfg, inProgressDir, linkDest) {
    var a = ["rsync", "-aH", "--relative", "--numeric-ids", "--delete", "--delete-excluded",
             "--info=stats2,progress2", "--no-inc-recursive"];
    if (linkDest) a.push("--link-dest=" + linkDest);
    (cfg.excludes || []).forEach(function (e) { e = String(e).trim(); if (e) a.push("--exclude=" + e); });
    if (cfg.maxFileSize) a.push("--max-size=" + cfg.maxFileSize);
    a.push("--");
    backupSources(cfg.sources).forEach(function (s) { a.push(s); });
    a.push(inProgressDir.replace(/\/*$/, "") + "/");
    return a;
}
// Con --relative, "/home/u/" dejaría la copia en <dir>/u/. El marcador "/./" indica qué parte de la ruta
// se conserva: "/./home/u/" -> <dir>/home/u/ (probado con rsync 3.2.8).
function backupSources(sources) {
    return sources.map(function (s) { return "/./" + normalize(s).replace(/^\//, "") + "/"; });
}

// Plan completo de una pasada, como listas argv (nada de sh -c con texto del usuario).
// name: sello nuevo; prevName: instantánea anterior para --link-dest (o "" si es la primera).
// Devuelve { steps: [argv...], inProgress, finalDir, linkDest }. Los pasos se ejecutan en orden y se aborta al primer fallo.
function runPlan(cfg, name, prevName) {
    var root = snapshotRoot(cfg.dest);
    var inProgress = root + "/.inprogress";
    var linkDest = prevName && isStamp(prevName) ? snapshotPath(cfg.dest, prevName) : "";
    return {
        inProgress: inProgress,
        finalDir: snapshotPath(cfg.dest, name),
        linkDest: linkDest,
        steps: [
            ["mkdir", "-p", "--", root],
            ["rm", "-rf", "--one-file-system", "--", inProgress],   // restos de una pasada interrumpida
            ["mkdir", "--", inProgress]
        ].concat([backupArgv(cfg, inProgress, linkDest)]).concat(finalizeArgvs(cfg.dest, name))
    };
}

// rsync: 0 ok; 24 ficheros desaparecidos durante la copia (normal en un escritorio); 23 errores parciales.
function interpretExit(code) {
    if (code === 0 || code === 24) return { ok: true, level: "ok" };
    if (code === 23) return { ok: true, level: "warning" };
    return { ok: false, level: "error" };
}

function parseProgress(line) {
    var m = /\s(\d{1,3})%\s/.exec(line);
    return m ? Math.min(100, parseInt(m[1])) : -1;
}

function parseStats(text) {
    var m = /Total transferred file size:\s*([\d,.]+)\s*bytes/.exec(text), n = /Number of regular files transferred:\s*([\d,.]+)/.exec(text);
    var clean = function (x) { return x ? parseInt(x[1].replace(/[,.]/g, "")) : 0; };
    return { bytes: clean(m), files: clean(n) };
}

// ---- retención escalonada ----
function keyOf(d, tier) {
    var y = d.getFullYear(), mo = pad(d.getMonth() + 1), da = pad(d.getDate());
    if (tier === "hourly") return y + "-" + mo + "-" + da + "T" + pad(d.getHours());
    if (tier === "daily") return y + "-" + mo + "-" + da;
    if (tier === "monthly") return y + "-" + mo;
    // semana ISO
    var t = new Date(Date.UTC(y, d.getMonth(), d.getDate()));
    var dow = t.getUTCDay() || 7;
    t.setUTCDate(t.getUTCDate() + 4 - dow);
    var y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
    return t.getUTCFullYear() + "-W" + pad(Math.ceil(((t - y0) / 86400000 + 1) / 7));
}

// names: sellos; devuelve { keep:[], remove:[], reasons:{nombre:[niveles]} }. Siempre conserva la más reciente.
function retain(names, policy) {
    policy = Object.assign({}, DEFAULT_RETENTION, policy || {});
    var snaps = names.map(function (n) { return { name: n, date: parseStamp(n) }; })
                     .filter(function (s) { return s.date; })
                     .sort(function (a, b) { return b.date - a.date; });
    var keep = {}, reasons = {};
    function mark(s, why) { keep[s.name] = true; (reasons[s.name] = reasons[s.name] || []).push(why); }
    if (snaps.length) mark(snaps[0], "latest");
    ["hourly", "daily", "weekly", "monthly"].forEach(function (tier) {
        var seen = {}, count = 0;
        for (var i = 0; i < snaps.length && count < policy[tier]; i++) {
            var k = keyOf(snaps[i].date, tier);
            if (seen[k]) continue;
            seen[k] = true; count++;
            mark(snaps[i], tier);
        }
    });
    var k = [], r = [];
    snaps.forEach(function (s) { (keep[s.name] ? k : r).push(s.name); });
    return { keep: k, remove: r, reasons: reasons };
}

// Solo se borran carpetas con sello válido dentro del almacén.
function pruneArgv(dest, name) {
    if (!isStamp(name)) return null;
    return ["rm", "-rf", "--one-file-system", "--", snapshotPath(dest, name)];
}

function finalizeArgvs(dest, name) {
    var root = snapshotRoot(dest);
    return [
        ["mv", "--", root + "/.inprogress", root + "/" + name],
        ["ln", "-sfn", "--", name, root + "/latest"]
    ];
}

// ---- programación ----
function shouldRun(o) {
    // o: { enabled, running, nowMs, lastMs, intervalHours, destAvailable }
    if (!o.enabled || o.running || !o.destAvailable) return false;
    if (!o.lastMs) return true;
    return o.nowMs - o.lastMs >= o.intervalHours * 3600000;
}

// ---- exploración ----
var FIND_FMT = "%y|%s|%T@|%P\n";
function listArgv(dir) { return ["find", dir, "-mindepth", "1", "-maxdepth", "1", "-printf", FIND_FMT]; }
function searchArgv(dir, query) { return ["find", dir, "-mindepth", "1", "-iname", "*" + query.replace(/[*?\[\]\\]/g, "\\$&") + "*", "-printf", FIND_FMT]; }

function parseList(text) {
    var out = [];
    text.split("\n").forEach(function (l) {
        var i1 = l.indexOf("|"), i2 = l.indexOf("|", i1 + 1), i3 = l.indexOf("|", i2 + 1);
        if (i1 < 0 || i2 < 0 || i3 < 0) return;
        var rel = l.slice(i3 + 1);
        if (!rel) return;
        out.push({ type: l.slice(0, i1), size: parseInt(l.slice(i1 + 1, i2)), mtime: Math.round(parseFloat(l.slice(i2 + 1, i3)) * 1000),
                   path: rel, name: rel.split("/").pop() });
    });
    out.sort(function (a, b) { return (a.type === "d") !== (b.type === "d") ? (a.type === "d" ? -1 : 1) : a.name.localeCompare(b.name); });
    return out;
}

// ---- diff (instantánea -> actual) ----
// rsync -n --delete SNAP/ ACTUAL/: lo que haría falta para dejar "actual" igual que la instantánea (ver parseDiff).
function diffArgv(snapDir, currentDir, excludes) {
    // -c: compara el contenido (rsync por defecto solo mira tamaño y mtime en segundos). Es más lento, pero aquí importa acertar.
    var a = ["rsync", "-rlptgoDc", "-n", "--delete", "--out-format=%i|%n"];
    (excludes || []).forEach(function (e) { e = String(e).trim(); if (e) a.push("--exclude=" + e); });
    a.push("--", snapDir.replace(/\/*$/, "/"), currentDir.replace(/\/*$/, "/"));
    return a;
}

// Salida real de: rsync -rlptgoD -n --delete --out-format='%i|%n' SNAP/ ACTUAL/
//   "*deleting  |ruta"     -> existe ahora y no estaba en la instantánea (newSince)
//   ">f+++++++++|ruta"     -> estaba en la instantánea y ya no existe (deletedSince)
//   ">f.s.......|ruta"     -> cambiado (modified)
// Los directorios (con "/" final o "cd") se omiten: solo interesan ficheros.
function parseDiff(text) {
    var out = [];
    text.split("\n").forEach(function (l) {
        var m;
        if ((m = /^\*deleting\s*\|?(.*)$/.exec(l))) {
            var p = m[1].trim();
            if (p && p.charAt(p.length - 1) !== "/") out.push({ kind: "newSince", path: p });
            return;
        }
        m = /^([<>ch.*][fdLDS][.+?a-zA-Z0-9]{9})\|(.*)$/.exec(l);
        if (!m) return;
        var code = m[1], p = m[2];
        if (!p || p.charAt(p.length - 1) === "/" || code.charAt(1) === "d") return;
        var attrs = code.slice(2);
        if (attrs === "+++++++++") out.push({ kind: "deletedSince", path: p });
        else if (/[^.]/.test(attrs)) out.push({ kind: "modified", path: p });
    });
    return out;
}

// ---- restauración ----
function validRelPath(p) {
    return typeof p === "string" && p.charAt(0) === "/" && p.split("/").indexOf("..") < 0 && p.length > 1;
}

// original: ruta absoluta original; targetDir: carpeta donde dejarlo (por defecto la carpeta padre original).
// mode: "keep" (no pisa nada) | "overwrite" (guarda lo actual como .pre-restore-SELLO)
function restoreArgv(dest, name, original, targetDir, mode, nowStamp) {
    if (!validRelPath(original) || !isStamp(name)) return null;
    var src = pathInSnapshot(dest, name, original);
    var parent = normalize(original).split("/").slice(0, -1).join("/") || "/";
    var a = ["rsync", "-aH"];
    if (mode === "overwrite") { a.push("--backup"); a.push("--suffix=.pre-restore-" + (nowStamp || "backup")); }
    else a.push("--ignore-existing");
    a.push("--", src, (targetDir || parent).replace(/\/*$/, "") + "/");
    return a;
}

// ---- discos ----
function parseLsblk(jsonText) {
    var data;
    try { data = JSON.parse(jsonText); } catch (e) { return []; }
    var out = [];
    (function walk(list, parent) {
        (list || []).forEach(function (d) {
            var removable = d.rm === true || d.rm === "1" || d.rm === 1 || d.hotplug === true || d.hotplug === "1" || d.hotplug === 1 || d.tran === "usb";
            var mp = d.mountpoint || (d.mountpoints && d.mountpoints.filter(Boolean)[0]) || "";
            if (mp && mp !== "/" && mp.indexOf("/boot") !== 0 && (removable || (parent && parent.removable)))
                out.push({ name: d.name, label: d.label || d.name, mountpoint: mp, size: d.size || "", fstype: d.fstype || "", supported: UNSUPPORTED_FS.indexOf(d.fstype || "") < 0 });
            walk(d.children, { removable: removable });
        });
    })(data.blockdevices, null);
    return out;
}
