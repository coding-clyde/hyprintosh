// Pruebas de shell/services/timemachine.js: lógica pura y, sobre todo, pruebas de verdad con rsync real
// en un directorio temporal. Ejecutar: node --test tests/timemachine.test.mjs
import { test, before, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "../shell/services/timemachine.js"), "utf8");
// Carga el .js de QML (sin .pragma library) exponiendo todas sus funciones y constantes de nivel superior.
const names = [...src.matchAll(/^function (\w+)\(/gm)].map((m) => m[1])
    .concat([...src.matchAll(/^var (\w+) =/gm)].map((m) => m[1]));
const M = new Function(src.replace(".pragma library", "") + "\nreturn {" + names.join(",") + "};")();

// Ejecuta argv sin shell (como hace Process{command:[...]}).
function run(argv) { return spawnSync(argv[0], argv.slice(1), { encoding: "utf8" }); }

// ---------- lógica pura ----------

test("sellos: ida y vuelta y rechazo de fechas imposibles", () => {
    const d = new Date(2026, 11, 17, 9, 5, 3);
    assert.equal(M.stamp(d), "2026-12-17_090503");
    assert.equal(M.parseStamp("2026-12-17_090503").getTime(), d.getTime());
    assert.equal(M.parseStamp("2025-02-30_100000"), null);
    assert.equal(M.parseStamp("2026-12-17"), null);
    assert.equal(M.parseStamp(".inprogress"), null);
    assert.equal(M.isStamp("latest"), false);
});

test("rutas: normalize, isInside y snapshotPath", () => {
    assert.equal(M.normalize("/a//b/./c/../d/"), "/a/b/d");
    assert.equal(M.isInside("/home/u/docs", "/home/u"), true);
    assert.equal(M.isInside("/home/u", "/home/u"), true);
    assert.equal(M.isInside("/home/user", "/home/u"), false, "prefijo de nombre no es contención");
    assert.equal(M.isInside("/x", "/"), true);
    assert.equal(M.snapshotPath("/mnt/d/", "2026-01-01_000000"), "/mnt/d/hyprintosh-backup/2026-01-01_000000");
});

test("exclusiones por defecto: cachés sí, documentos y descargas no", () => {
    assert.ok(M.DEFAULT_EXCLUDES.includes(".cache"));
    assert.ok(M.DEFAULT_EXCLUDES.includes("**/.local/share/Trash"));
    assert.ok(!M.DEFAULT_EXCLUDES.some((e) => /Downloads|Documents|Steam/.test(e)));
});

test("argv de rsync: /./ para conservar la ruta, enlace y exclusiones sin shell", () => {
    const cfg = { dest: "/mnt/d", sources: ["/home/u"], excludes: [".cache", " "] };
    const a = M.backupArgv(cfg, "/mnt/d/hyprintosh-backup/.inprogress", "/mnt/d/hyprintosh-backup/2026-01-01_000000");
    assert.equal(a[0], "rsync");
    assert.ok(a.includes("--relative"));
    assert.ok(a.includes("--link-dest=/mnt/d/hyprintosh-backup/2026-01-01_000000"));
    assert.ok(a.includes("--exclude=.cache"));
    assert.equal(a.filter((x) => x.startsWith("--exclude=")).length, 1, "las exclusiones vacías se descartan");
    const i = a.indexOf("--");
    assert.equal(a[i + 1], "/./home/u/");
    assert.equal(a[a.length - 1], "/mnt/d/hyprintosh-backup/.inprogress/");
    assert.equal(M.backupArgv(cfg, "/x").some((x) => x.startsWith("--link-dest")), false);
});

test("plan de una pasada: orden de pasos y --link-dest solo si hay anterior", () => {
    const cfg = { dest: "/mnt/d", sources: ["/home/u"], excludes: [] };
    const first = M.runPlan(cfg, "2026-12-17_120000", "");
    assert.equal(first.linkDest, "");
    assert.equal(first.steps[0][0], "mkdir");
    assert.equal(first.steps[first.steps.length - 2][0], "mv");
    assert.deepEqual(first.steps[first.steps.length - 2].slice(-2),
        ["/mnt/d/hyprintosh-backup/.inprogress", "/mnt/d/hyprintosh-backup/2026-12-17_120000"]);
    const next = M.runPlan(cfg, "2026-12-17_130000", "2026-12-17_120000");
    assert.equal(next.linkDest, "/mnt/d/hyprintosh-backup/2026-12-17_120000");
    assert.ok(next.steps.some((s) => s[0] === "rsync" && s.includes("--link-dest=" + next.linkDest)));
    assert.equal(M.runPlan(cfg, "2026-12-17_130000", "../../etc").linkDest, "", "un nombre anterior inválido no se usa");
});

test("validación: rutas relativas, origen vacío, destino dentro del origen, FS sin enlaces, espacio", () => {
    const ok = { dest: "/mnt/d", fstype: "ext4", mountTarget: "/mnt/d", availBytes: 5e11, sources: ["/home/u"] };
    const cfgOk = { dest: "/mnt/d", sources: ["/home/u"], minFreeBytes: 1e9 };
    assert.equal(M.preflight(cfgOk, ok).ok, true);

    assert.equal(M.preflight({ dest: "rel", sources: ["/home/u"] }, ok).ok, false);
    assert.equal(M.preflight({ dest: "/mnt/d", sources: [] }, ok).ok, false);
    assert.equal(M.preflight({ dest: "/mnt/d", sources: ["home"] }, ok).ok, false);

    const inside = M.preflight({ dest: "/home/u/copias", sources: ["/home/u"] },
        { ...ok, dest: "/home/u/copias", sources: ["/home/u"] });
    assert.equal(inside.ok, false);
    assert.ok(inside.errors.some((e) => e.includes("dentro del origen")));

    const vfat = M.preflight({ dest: "/mnt/d", sources: ["/home/u"] }, { ...ok, fstype: "vfat" });
    assert.ok(vfat.errors.some((e) => e.includes("enlaces duros")));

    const noMount = M.preflight({ dest: "/mnt/d", sources: ["/home/u"], requireMount: true }, { ...ok, mountTarget: "/" });
    assert.ok(noMount.errors.some((e) => e.includes("disco montado")));

    const full = M.preflight({ dest: "/mnt/d", sources: ["/home/u"], minFreeBytes: 1e12 }, ok);
    assert.ok(full.errors.some((e) => e.includes("Espacio libre insuficiente")));
});

test("programación: solo si está activa, no corre, el destino está montado y toca", () => {
    const base = { enabled: true, running: false, nowMs: 10 * 3600000, lastMs: 0, intervalHours: 4, destAvailable: true };
    assert.equal(M.shouldRun(base), true);
    assert.equal(M.shouldRun({ ...base, destAvailable: false }), false, "disco desconectado: no copia");
    assert.equal(M.shouldRun({ ...base, enabled: false }), false);
    assert.equal(M.shouldRun({ ...base, running: true }), false);
    assert.equal(M.shouldRun({ ...base, lastMs: 7 * 3600000 }), false, "hace 3 h, intervalo 4 h");
    assert.equal(M.shouldRun({ ...base, lastMs: 6 * 3600000 }), true, "hace 4 h");
});

test("semanas ISO en el cambio de año", () => {
    assert.equal(M.keyOf(new Date(2027, 0, 1), "weekly"), "2026-W53");
    assert.equal(M.keyOf(new Date(2026, 11, 31), "weekly"), "2026-W53");
    assert.equal(M.keyOf(new Date(2026, 0, 1), "weekly"), "2026-W01");
});

test("retención escalonada: cuenta por tramo y conserva siempre la más reciente", () => {
    // Una instantánea cada hora durante 60 días.
    const names = [];
    const t0 = new Date(2026, 9, 1, 0, 0, 0);
    for (let h = 0; h < 60 * 24; h++) names.push(M.stamp(new Date(t0.getTime() + h * 3600000)));
    const r = M.retain(names);
    const count = (tier) => names.filter((n) => r.reasons[n] && r.reasons[n].includes(tier)).length;
    assert.equal(count("hourly"), 24);
    assert.equal(count("daily"), 14);
    assert.equal(count("weekly"), 8);
    assert.equal(count("monthly"), 2, "octubre y noviembre (60 días desde el 1 de octubre)");
    assert.ok(r.keep.includes(names[names.length - 1]), "la más reciente siempre se conserva");
    assert.equal(r.keep.length + r.remove.length, names.length);
});

test("retención: ejemplo pequeño exacto y mes de 12 tramos", () => {
    const names = ["2026-12-17_120000", "2026-12-17_110000", "2026-12-16_090000"];
    const r = M.retain(names, { hourly: 1, daily: 2, weekly: 0, monthly: 0 });
    assert.deepEqual(r.keep.sort(), ["2026-12-16_090000", "2026-12-17_120000"]);
    assert.deepEqual(r.remove, ["2026-12-17_110000"]);
    assert.deepEqual(r.reasons["2026-12-17_120000"], ["latest", "hourly", "daily"]);

    // Una al mes durante dos años: 12 meses conservados.
    const monthly = [];
    for (let m = 0; m < 24; m++) monthly.push(M.stamp(new Date(2025, m, 15, 3, 0, 0)));
    const rm = M.retain(monthly);
    assert.equal(monthly.filter((n) => rm.reasons[n] && rm.reasons[n].includes("monthly")).length, 12);
});

test("retención: nombres que no son sellos se ignoran y nunca se borran", () => {
    const r = M.retain(["latest", ".inprogress", "2026-12-17_120000"]);
    assert.deepEqual(r.keep, ["2026-12-17_120000"]);
    assert.deepEqual(r.remove, []);
});

test("prune: solo carpetas con sello válido", () => {
    assert.equal(M.pruneArgv("/mnt/d", "latest"), null);
    assert.equal(M.pruneArgv("/mnt/d", "../../home"), null);
    assert.deepEqual(M.pruneArgv("/mnt/d", "2026-01-01_000000").slice(0, 2), ["rm", "-rf"]);
});

test("restauración: validación de rutas y modos", () => {
    const name = "2026-12-17_120000";
    assert.equal(M.restoreArgv("/mnt/d", name, "relativa/x", null, "keep"), null);
    assert.equal(M.restoreArgv("/mnt/d", name, "/home/u/../../etc/passwd", null, "keep"), null);
    assert.equal(M.restoreArgv("/mnt/d", "latest", "/home/u/x", null, "keep"), null);
    const keep = M.restoreArgv("/mnt/d", name, "/home/u/doc.txt", null, "keep");
    assert.ok(keep.includes("--ignore-existing"));
    assert.equal(keep[keep.length - 1], "/home/u/", "por defecto vuelve a la carpeta original");
    assert.equal(keep[keep.length - 2], "/mnt/d/hyprintosh-backup/" + name + "/home/u/doc.txt");
    const over = M.restoreArgv("/mnt/d", name, "/home/u/doc.txt", "/tmp/x", "overwrite", "2026-12-18_000000");
    assert.ok(over.includes("--backup") && over.includes("--suffix=.pre-restore-2026-12-18_000000"));
    assert.equal(over[over.length - 1], "/tmp/x/");
});

test("analizador de listados (find) con nombres que llevan |", () => {
    const out = "d|4096|1765965600.5|proj\nf|14|1765965601.25|proj/a.txt\nf|3|1765965600|weird|name.txt\n";
    const l = M.parseList(out);
    assert.equal(l[0].type, "d", "las carpetas van primero");
    assert.equal(l[1].path, "proj/a.txt");
    assert.equal(l[1].name, "a.txt");
    assert.equal(l[2].name, "weird|name.txt", "el nombre es todo lo que va tras la última ruta, con | incluidos");
    assert.equal(l[2].path, "weird|name.txt");
    assert.equal(l[1].mtime, 1765965601250);
});

test("búsqueda: el texto del usuario se escapa para find y viaja como argumento", () => {
    const a = M.searchArgv("/s", "a*b?[");
    assert.equal(a[a.indexOf("-iname") + 1], "*a\\*b\\?\\[*");
    assert.equal(a[0], "find");
});

test("analizador de diferencias con la salida real de rsync --out-format", () => {
    const real = [
        "*deleting  |.cache/c",
        "*deleting  |.cache/",
        ">f+++++++++|keep.txt",
        ">f.s.......|proj/a.txt",
        ">f..t......|x.txt",
        "cd+++++++++|proj/"
    ].join("\n");
    const d = M.parseDiff(real);
    assert.deepEqual(d, [
        { kind: "newSince", path: ".cache/c" },
        { kind: "deletedSince", path: "keep.txt" },
        { kind: "modified", path: "proj/a.txt" },
        { kind: "modified", path: "x.txt" }
    ]);
});

test("progreso, estadísticas y códigos de salida de rsync", () => {
    assert.equal(M.parseProgress("     12,345,678  45%    5.12MB/s    0:00:01"), 45);
    assert.equal(M.parseProgress("sin porcentaje"), -1);
    const st = M.parseStats("Total transferred file size: 1,234,567 bytes\nNumber of regular files transferred: 42\n");
    assert.deepEqual(st, { bytes: 1234567, files: 42 });
    assert.equal(M.interpretExit(0).level, "ok");
    assert.equal(M.interpretExit(24).level, "ok", "ficheros que desaparecen durante la copia no son fallo");
    assert.equal(M.interpretExit(23).level, "warning");
    assert.equal(M.interpretExit(11).ok, false);
});

test("discos: lsblk JSON, solo extraíbles y con sistema de archivos admitido", () => {
    const json = JSON.stringify({ blockdevices: [
        { name: "sda", rm: false, mountpoint: null, children: [{ name: "sda1", mountpoint: "/", fstype: "ext4" }] },
        { name: "sdb", rm: true, tran: "usb", children: [{ name: "sdb1", label: "Copias", mountpoint: "/mnt/copias", size: "1T", fstype: "ext4" }] },
        { name: "sdc", hotplug: true, children: [{ name: "sdc1", mountpoint: "/run/media/u/USB", fstype: "vfat" }] }
    ] });
    const d = M.parseLsblk(json);
    assert.equal(d.length, 2);
    assert.equal(d[0].label, "Copias");
    assert.equal(d[0].supported, true);
    assert.equal(d[1].supported, false);
    assert.deepEqual(M.parseLsblk("no es json"), []);
});

test("tamaño legible", () => {
    assert.equal(M.gib(2.5 * 1073741824), "2.5 GiB");
});

// ---------- pruebas con rsync real ----------

let T, SRC, SRC_ROOT, DST, NAME1, NAME2, CFG;
const KEY = (n) => M.pathInSnapshot(DST, n, SRC_ROOT); // carpeta del origen dentro de una instantánea

before(() => {
    T = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), "tm-test-"));
    SRC = path.join(T, "src", "home", "u");
    SRC_ROOT = SRC;
    DST = path.join(T, "dst");
    fs.mkdirSync(DST, { recursive: true });
    const w = (p, c) => { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, c); };
    w(path.join(SRC, "keep.txt"), "k\n");
    w(path.join(SRC, "proj", "a.txt"), "a\n");
    w(path.join(SRC, ".cache", "c"), "cache\n");
    w(path.join(SRC, "proj", "node_modules", "n"), "n\n");
    w(path.join(SRC, "Downloads", "d"), "d\n");
    w(path.join(SRC, ".local", "share", "Trash", "files", "t"), "t\n");
    w(path.join(SRC, ".var", "app", "x", "cache", "v"), "v\n");
    NAME1 = "2026-12-15_100000";
    NAME2 = "2026-12-16_100000";
    CFG = { dest: DST, sources: [SRC], excludes: M.DEFAULT_EXCLUDES };
});

after(() => { if (T) fs.rmSync(T, { recursive: true, force: true }); });

// Ejecuta el plan real de una pasada; devuelve la salida de rsync.
function backup(name, prev) {
    const plan = M.runPlan(CFG, name, prev);
    let out = "";
    for (const step of plan.steps) {
        const r = run(step);
        assert.equal(r.status, 0, "fallo en " + step.slice(0, 2).join(" ") + ": " + r.stderr);
        if (step[0] === "rsync") out = r.stdout;
    }
    return out;
}

test("sonda real: detecta espacio, FS, instantáneas y .inprogress", () => {
    fs.mkdirSync(path.join(DST, "hyprintosh-backup", ".inprogress"), { recursive: true });
    const probe = M.parseProbe(run(M.probeArgv(DST, [SRC])).stdout, 1);
    assert.equal(probe.dest, fs.realpathSync(DST));
    assert.equal(probe.sources[0], fs.realpathSync(SRC));
    assert.ok(probe.availBytes > 0, "espacio libre leído");
    assert.ok(probe.fstype.length > 0, "FS leído");
    assert.equal(probe.inProgress, true, "un .inprogress huérfano debe verse (ls -A)");
    fs.rmSync(path.join(DST, "hyprintosh-backup"), { recursive: true });
});

test("primera copia: layout, exclusiones y enlace latest", () => {
    const out = backup(NAME1, "");
    const root = path.join(DST, "hyprintosh-backup");
    assert.ok(fs.existsSync(path.join(root, NAME1)), "instantánea con sello");
    assert.equal(fs.existsSync(path.join(root, ".inprogress")), false, ".inprogress renombrado");
    assert.equal(fs.readlinkSync(path.join(root, "latest")), NAME1);
    const snap = path.join(root, NAME1);
    assert.equal(fs.readFileSync(path.join(KEY(NAME1), "keep.txt"), "utf8"), "k\n");
    assert.equal(fs.existsSync(path.join(KEY(NAME1), ".cache")), false, "cachés excluidas");
    assert.equal(fs.existsSync(path.join(KEY(NAME1), "proj", "node_modules")), false);
    assert.equal(fs.existsSync(path.join(KEY(NAME1), ".var", "app", "x", "cache")), false);
    assert.equal(fs.existsSync(path.join(KEY(NAME1), ".local", "share", "Trash")), false);
    assert.equal(fs.existsSync(path.join(KEY(NAME1), "Downloads", "d")), true, "Descargas se respaldan por defecto");
    assert.ok(fs.existsSync(snap));
    const st = M.parseStats(out);
    assert.ok(st.files >= 3, "stats2 reconocidas: " + JSON.stringify(st));
});

test("segunda copia incremental: hardlinks por inodo, y solo lo cambiado ocupa espacio", () => {
    fs.writeFileSync(path.join(SRC, "proj", "a.txt"), "cambiado\n");
    fs.writeFileSync(path.join(SRC, "new.txt"), "nuevo\n");
    backup(NAME2, NAME1);
    const p1 = path.join(KEY(NAME1), "keep.txt"), p2 = path.join(KEY(NAME2), "keep.txt");
    const s1 = fs.statSync(p1), s2 = fs.statSync(p2);
    assert.equal(s1.ino, s2.ino, "keep.txt sin cambios comparte inodo con la anterior");
    assert.ok(s2.nlink >= 2, "enlaces duros entre las dos instantáneas: " + s2.nlink);
    assert.notEqual(fs.statSync(path.join(KEY(NAME1), "proj", "a.txt")).ino,
                    fs.statSync(path.join(KEY(NAME2), "proj", "a.txt")).ino, "a.txt cambiado tiene inodo nuevo");
    assert.equal(fs.readFileSync(path.join(KEY(NAME1), "proj", "a.txt"), "utf8"), "a\n", "la antigua no se toca");
    assert.equal(fs.readlinkSync(path.join(DST, "hyprintosh-backup", "latest")), NAME2);
});

test("comparar instantánea con el origen: diff real", () => {
    fs.rmSync(path.join(SRC, "keep.txt"));
    // Mismo tamaño que la instantánea ("cambiado\n") y, casi seguro, mismo segundo de mtime: solo -c lo detecta.
    fs.writeFileSync(path.join(SRC, "proj", "a.txt"), "otra vez\n");
    fs.writeFileSync(path.join(SRC, "extra.txt"), "x\n");
    const r = run(M.diffArgv(KEY(NAME2), SRC, M.DEFAULT_EXCLUDES));
    assert.equal(r.status, 0, r.stderr);
    const d = M.parseDiff(r.stdout);
    const by = (k) => d.filter((x) => x.kind === k).map((x) => x.path).sort();
    assert.deepEqual(by("deletedSince"), ["keep.txt"]);
    assert.deepEqual(by("modified"), ["proj/a.txt"]);
    assert.deepEqual(by("newSince"), ["extra.txt"]);
});

test("restaurar: sin confirmar no pisa; con overwrite guarda lo actual", () => {
    // Un archivo borrado se recupera en modo "keep".
    const r1 = run(M.restoreArgv(DST, NAME2, path.join(SRC, "keep.txt"), null, "keep"));
    assert.equal(r1.status, 0, r1.stderr);
    assert.equal(fs.readFileSync(path.join(SRC, "keep.txt"), "utf8"), "k\n");

    // Un archivo distinto NO se sobrescribe en modo "keep".
    fs.writeFileSync(path.join(SRC, "proj", "a.txt"), "mio\n");
    const r2 = run(M.restoreArgv(DST, NAME2, path.join(SRC, "proj", "a.txt"), null, "keep"));
    assert.equal(r2.status, 0, r2.stderr);
    assert.equal(fs.readFileSync(path.join(SRC, "proj", "a.txt"), "utf8"), "mio\n", "modo keep no pisa");

    // Con overwrite se reemplaza y lo anterior queda con sufijo.
    const stamp = "2026-12-18_000000";
    const r3 = run(M.restoreArgv(DST, NAME2, path.join(SRC, "proj", "a.txt"), null, "overwrite", stamp));
    assert.equal(r3.status, 0, r3.stderr);
    assert.equal(fs.readFileSync(path.join(SRC, "proj", "a.txt"), "utf8"), "cambiado\n", "versión de la instantánea 2");
    assert.equal(fs.readFileSync(path.join(SRC, "proj", "a.txt.pre-restore-" + stamp), "utf8"), "mio\n");
});

test("restaurar una carpeta de otra instantánea a un destino distinto", () => {
    const dest = path.join(T, "restaurado");
    fs.mkdirSync(dest);
    const r = run(M.restoreArgv(DST, NAME1, path.join(SRC, "proj"), dest, "keep"));
    assert.equal(r.status, 0, r.stderr);
    assert.equal(fs.readFileSync(path.join(dest, "proj", "a.txt"), "utf8"), "a\n", "versión de la primera instantánea");
});

test("poda: se borran las que sobran, la más reciente y el enlace latest se mantienen", () => {
    const extra1 = "2026-11-01_100000", extra2 = "2026-11-02_100000";
    const root = path.join(DST, "hyprintosh-backup");
    run(["cp", "-al", path.join(root, NAME1), path.join(root, extra1)]);
    run(["cp", "-al", path.join(root, NAME1), path.join(root, extra2)]);
    const all = fs.readdirSync(root).filter(M.isStamp);
    const r = M.retain(all, { hourly: 0, daily: 2, weekly: 0, monthly: 0 });
    assert.deepEqual(r.remove.sort(), [extra1, extra2]);
    for (const n of r.remove) {
        const argv = M.pruneArgv(DST, n);
        assert.equal(run(argv).status, 0);
    }
    assert.equal(fs.existsSync(path.join(root, extra1)), false);
    assert.equal(fs.existsSync(path.join(root, NAME1)), true);
    assert.equal(fs.readFileSync(path.join(KEY(NAME1), "keep.txt"), "utf8"), "k\n", "las que quedan siguen íntegras");
    assert.equal(fs.readlinkSync(path.join(root, "latest")), NAME2);
    assert.equal(M.pruneArgv(DST, "latest"), null);
});

test("destino dentro del origen: rechazado con la sonda real", () => {
    const dest = path.join(SRC, "copias");
    fs.mkdirSync(dest, { recursive: true });
    const probe = M.parseProbe(run(M.probeArgv(dest, [SRC])).stdout, 1);
    const p = M.preflight({ dest, sources: [SRC] }, probe);
    assert.equal(p.ok, false);
    assert.ok(p.errors.some((e) => e.includes("dentro del origen")), JSON.stringify(p.errors));
});

test("destino correcto: aceptado y espacio insuficiente detectado con datos reales", () => {
    const probe = M.parseProbe(run(M.probeArgv(DST, [SRC])).stdout, 1);
    assert.equal(M.preflight({ dest: DST, sources: [SRC], minFreeBytes: 1 }, probe).ok, true);
    const full = M.preflight({ dest: DST, sources: [SRC], minFreeBytes: Number.MAX_SAFE_INTEGER }, probe);
    assert.equal(full.ok, false);
    assert.ok(full.errors.some((e) => e.includes("Espacio libre insuficiente")));
    const mount = M.preflight({ dest: DST, sources: [SRC], requireMount: true }, probe);
    assert.equal(mount.errors.some((e) => e.includes("disco montado")), probe.mountTarget === "/" || probe.mountTarget === "",
        "solo se exige disco aparte cuando el destino está en la raíz");
});
