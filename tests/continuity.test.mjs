// Pruebas de continuidad: lógica pura (shell/services/continuity.js) y scripts/clipsync.sh de verdad,
// con un kdeconnect-cli y un wl-paste falsos en un PATH temporal y dos equipos simulados.
// Ejecutar: node --test tests/continuity.test.mjs
// Los tests marcados con { todo } documentan fallos conocidos de código que este frente no puede tocar
// (ver docs/continuidad.md): se ejecutan y se muestran como TODO, pero no tumban la suite.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const repo = path.join(here, "..");
const CLIP = path.join(repo, "scripts", "clipsync.sh");

const src = fs.readFileSync(path.join(repo, "shell", "services", "continuity.js"), "utf8").replace(".pragma library", "");
const C = new Function(src + `
return { norm, validDeviceId, decodeFileUri, parseUriList, validSharePath, shareCommands, shareUrlCommand,
  shareTextCommand, isUrl, classifyText, deviceStatus, sendableDevices, humanSize, addHistory, ignoredName,
  scanReceived, parseListing, kindFromWindow, handoffPlan, clipType, isSensitive, luhn, looksLikeCard,
  looksLikePassword, appExcluded, parseQuery, dateRange, searchClips, stampSeen, validName, KIND_LABEL,
  DEFAULT_EXCLUDED_APPS, SENSITIVE_PATTERNS };
`)();

const FIXTURE = JSON.parse(fs.readFileSync(path.join(repo, "tests", "clipboard-sensitive.json"), "utf8"));

// ───────────── Share: validación y órdenes ─────────────

test("validDeviceId acepta ids de KDE Connect y rechaza lo que no lo es", () => {
    assert.equal(C.validDeviceId("a1b2c3d4_e5f60718"), true);
    for (const bad of ["", "abc", "x y", "a;rm", "$(id)", "a".repeat(65), undefined, 42])
        assert.equal(C.validDeviceId(bad), false, String(bad));
});

test("decodeFileUri decodifica file:// y rechaza hosts remotos o escapes rotos", () => {
    assert.equal(C.decodeFileUri("file:///home/u/Documentos/Informe%20final.pdf"), "/home/u/Documentos/Informe final.pdf");
    assert.equal(C.decodeFileUri("file://localhost/tmp/a"), "/tmp/a");
    assert.equal(C.decodeFileUri("file://servidor/tmp/a"), null);
    assert.equal(C.decodeFileUri("file:///tmp/%E0%A4%A"), null);
});

test("parseUriList: CRLF, comentarios, duplicados, rutas relativas fuera", () => {
    const out = C.parseUriList("# cabecera\r\nfile:///a/b.txt\r\n/a/b.txt\r\nrelativa.txt\r\n\r\nfile:///a/c%20d.txt\r\nhttps://x.org\r\n");
    assert.deepEqual(out, ["/a/b.txt", "/a/c d.txt"]);
});

test("shareCommands: una orden argv por archivo, la ruta nunca se interpreta como shell", () => {
    const weird = "/home/u/Descargas/$(touch pwned) `id`; rm -rf ~ 'x'.pdf";
    const r = C.shareCommands("abcd1234", ["/tmp/uno.txt", weird], "kdeconnect-cli");
    assert.equal(r.cmds.length, 2);
    assert.deepEqual(r.cmds[0].argv, ["kdeconnect-cli", "-d", "abcd1234", "--share=/tmp/uno.txt"]);
    assert.deepEqual(r.cmds[1].argv, ["kdeconnect-cli", "-d", "abcd1234", "--share=" + weird]);
    assert.equal(r.rejected.length, 0);
});

test("shareCommands rechaza rutas relativas, raíz, con saltos de línea y dispositivos no válidos", () => {
    const r = C.shareCommands("abcd1234", ["relativa.txt", "/", "/a\nb", "/ok.txt"]);
    assert.equal(r.cmds.length, 1);
    assert.equal(r.rejected.length, 3);
    const bad = C.shareCommands("no valido!", ["/ok.txt"]);
    assert.equal(bad.cmds.length, 0);
    assert.equal(bad.rejected.length, 1);
});

test("URL y texto: orden con '=' para que el valor nunca sea una opción", () => {
    assert.deepEqual(C.shareUrlCommand("abcd1234", " https://example.com/a?b=c ", "k"),
        ["k", "-d", "abcd1234", "--share=https://example.com/a?b=c"]);
    assert.equal(C.shareUrlCommand("abcd1234", "no es url"), null);
    assert.deepEqual(C.shareTextCommand("abcd1234", "--rm -rf", "k"), ["k", "-d", "abcd1234", "--share-text=--rm -rf"]);
    assert.equal(C.shareTextCommand("abcd1234", ""), null);
});

test("classifyText, isUrl y clipType", () => {
    assert.equal(C.classifyText("   "), "empty");
    assert.equal(C.classifyText("https://a.b/c"), "url");
    assert.equal(C.classifyText("hola"), "text");
    assert.equal(C.clipType("[[ binary data 12 KiB image/png ]]"), "image");
    assert.equal(C.clipType("[[ binary data 12 KiB application/x-zip ]]"), "binary");
    assert.equal(C.clipType("ftp://no-es-http"), "text");
});

test("deviceStatus y sendableDevices solo dejan enviar a dispositivos emparejados y alcanzables", () => {
    const devs = [{ paired: false, reachable: true }, { paired: true, reachable: false }, { paired: true, reachable: true }];
    assert.deepEqual(devs.map(d => C.deviceStatus(d).key), ["unpaired", "offline", "ready"]);
    assert.equal(C.sendableDevices(devs).length, 1);
});

test("humanSize y addHistory (más reciente primero, con tope)", () => {
    assert.equal(C.humanSize(512), "512 B");
    assert.equal(C.humanSize(1536), "1.5 KiB");
    assert.equal(C.humanSize(5 * 1024 * 1024), "5.0 MiB");
    let list = [];
    for (let i = 0; i < 5; i++) list = C.addHistory(list, { name: "f" + i, ts: 1000 + i }, 3);
    assert.deepEqual(list.map(e => e.name), ["f4", "f3", "f2"]);
});

// ───────────── Share: recepción (observar ~/Downloads) ─────────────

test("scanReceived: la primera lectura no notifica; un archivo nuevo se da por recibido tras dos lecturas iguales", () => {
    const old = { name: "viejo.pdf", size: 10, mtime: 1 };
    const s0 = C.scanReceived(null, [old]);
    assert.deepEqual(s0.ready, []);
    const s1 = C.scanReceived(s0.state, [old, { name: "nuevo.zip", size: 5, mtime: 2 }]);
    assert.deepEqual(s1.ready, [], "una sola lectura no basta");
    const s2 = C.scanReceived(s1.state, [old, { name: "nuevo.zip", size: 5, mtime: 2 }]);
    assert.deepEqual(s2.ready.map(f => f.name), ["nuevo.zip"]);
    const s3 = C.scanReceived(s2.state, [old, { name: "nuevo.zip", size: 5, mtime: 2 }]);
    assert.deepEqual(s3.ready, [], "no se notifica dos veces");
});

test("scanReceived: un archivo que todavía crece no se entrega; ignora temporales y ocultos", () => {
    const s0 = C.scanReceived(null, []);
    const s1 = C.scanReceived(s0.state, [{ name: "video.mp4", size: 100, mtime: 5 }, { name: "x.part", size: 1, mtime: 5 },
        { name: ".oculto", size: 1, mtime: 5 }, { name: "copia~", size: 1, mtime: 5 }]);
    const s2 = C.scanReceived(s1.state, [{ name: "video.mp4", size: 400, mtime: 6 }, { name: "x.part", size: 1, mtime: 5 }]);
    assert.deepEqual(s2.ready, []);
    const s3 = C.scanReceived(s2.state, [{ name: "video.mp4", size: 400, mtime: 6 }]);
    assert.deepEqual(s3.ready.map(f => f.name), ["video.mp4"]);
});

test("scanReceived: un archivo borrado y vuelto a crear se vuelve a notificar", () => {
    const f = { name: "a.txt", size: 3, mtime: 1 };
    let st = C.scanReceived(null, []).state;
    st = C.scanReceived(st, [f]).state;
    st = C.scanReceived(st, [f]).state;
    st = C.scanReceived(st, []).state;
    st = C.scanReceived(st, [f]).state;
    const r = C.scanReceived(st, [f]);
    assert.deepEqual(r.ready.map(x => x.name), ["a.txt"]);
});

test("parseListing lee la salida de find -printf con nombres con espacios", () => {
    const out = C.parseListing("mi archivo.pdf\t1024\t1700000000.5\nroto\tx\ty\n\t1\t2\n");
    assert.deepEqual(out, [{ name: "mi archivo.pdf", size: 1024, mtime: 1700000000.5 }]);
});

// ───────────── Handoff ─────────────

test("kindFromWindow reconoce las apps integradas por título y navegadores por clase", () => {
    assert.equal(C.kindFromWindow("Finder", "x"), "finder");
    assert.equal(C.kindFromWindow("Notas", ""), "notes");
    assert.equal(C.kindFromWindow("Visor", ""), "pdf");
    assert.equal(C.kindFromWindow("Galería", ""), "gallery");
    assert.equal(C.kindFromWindow("Mozilla Firefox", "firefox"), "browser");
    assert.equal(C.kindFromWindow("Terminal", "kitty"), "other");
});

test("handoffPlan: Finder con selección envía los archivos seleccionados", () => {
    const p = C.handoffPlan({ title: "Finder", finder: { path: "/home/u/D", selection: ["/home/u/D/a.pdf", "relativo"] } });
    assert.equal(p.kind, "finder");
    assert.deepEqual(p.items, [{ type: "file", value: "/home/u/D/a.pdf", label: "a.pdf" }]);
});

test("handoffPlan: navegador con URL en el portapapeles envía la URL; sin URL explica qué hacer", () => {
    const ok = C.handoffPlan({ title: "x", cls: "firefox", clipboard: "https://example.com" });
    assert.equal(ok.kind, "browser");
    assert.equal(ok.items[0].type, "url");
    const no = C.handoffPlan({ title: "x", cls: "firefox", clipboard: "texto suelto" });
    assert.equal(no.kind, "none");
    assert.match(no.hint, /Ctrl\+L/);
});

test("handoffPlan: sin archivo abierto cae al portapapeles y el origen se describe bien", () => {
    const p = C.handoffPlan({ title: "Notas", notes: { file: "" }, clipboard: "https://example.com" });
    assert.equal(p.items[0].type, "url");
    assert.equal(p.kind, "other", "los elementos vienen del portapapeles, no de Notas");
});

test("handoffPlan: la carpeta de Finder sin selección sale como item de tipo folder (la UI debe rechazarla)", () => {
    const p = C.handoffPlan({ title: "Finder", finder: { path: "/home/u/Documentos", selection: [] } });
    assert.equal(p.items[0].type, "folder");
});

test("handoffPlan: nada que continuar da kind none y una pista", () => {
    const p = C.handoffPlan({ title: "Terminal", cls: "kitty", clipboard: "" });
    assert.equal(p.kind, "none");
    assert.ok(p.hint.length > 0);
});

// ───────────── Sensibilidad (contraseñas, claves, tarjetas) ─────────────

test("isSensitive coincide con el fixture tests/clipboard-sensitive.json", () => {
    for (const c of FIXTURE)
        assert.equal(C.isSensitive(c.text), c.sensitive, `${c.why}: ${JSON.stringify(c.text)}`);
});

test("luhn y looksLikeCard", () => {
    assert.equal(C.luhn("4111111111111111"), true);
    assert.equal(C.luhn("4111111111111112"), false);
    assert.equal(C.looksLikeCard("tarjeta 4111 1111 1111 1111 caduca"), true);
    assert.equal(C.looksLikeCard("ref 1234 5678 9012"), false);
});

test("looksLikePassword: una sola palabra mixta sí; URLs, rutas, correos y UUID no", () => {
    assert.equal(C.looksLikePassword("Tr0ub4dor&3xK"), true);
    assert.equal(C.looksLikePassword("https://example.com/Pa55word"), false);
    assert.equal(C.looksLikePassword("/home/u/Doc.pdf"), false);
    assert.equal(C.looksLikePassword("Ab3dEfGh@x.org"), false);
    assert.equal(C.looksLikePassword("abcdefghijk"), false, "solo una clase");
});

// Hallazgo: la forma NFD de «contraseña» (n + tilde combinante) se detecta en JS porque `.{1,2}` cuenta
// unidades de código, pero el grep de clipsync.sh (LC_ALL=C) cuenta bytes y no la ve.
test("clipsync.sh y continuity.js coinciden con «contraseña» en NFD", async () => {
    const nfd = "mi contrasen\u0303a = Abc12345";
    assert.equal(C.isSensitive(nfd), true, "JS");
    const r = spawnSync("sh", [CLIP, "check"], { input: nfd, env: { ...process.env, LC_ALL: "C.UTF-8" } });
    assert.equal(r.status, 0, "shell");
});

// ───────────── Portapapeles universal: búsqueda, fijados, fechas ─────────────

test("parseQuery separa términos, frases, exclusiones y filtros", () => {
    const q = C.parseQuery('Tipo:Imagen fecha:HOY "Frase Exacta" -borrador fijados ruta');
    assert.equal(q.filters.tipo, "image");
    assert.equal(q.filters.fecha, "hoy");
    assert.equal(q.filters.fijados, true);
    assert.deepEqual(q.phrases, ["frase exacta"]);
    assert.deepEqual(q.not, ["borrador"]);
    assert.deepEqual(q.terms, ["ruta"]);
});

test("searchClips por texto (sin tildes ni mayúsculas), tipo, fijados y exclusiones", () => {
    const items = [
        { id: "1", preview: "Informe de ventas" },
        { id: "2", preview: "https://Example.com/ventas" },
        { id: "3", preview: "Compras y ventas", pinned: true },
        { id: "4", preview: "[[ binary data 9 KiB image/png ]]" }
    ];
    assert.deepEqual(C.searchClips(items, "VENTAS").map(i => i.id), ["1", "2", "3"]);
    assert.deepEqual(C.searchClips(items, "tipo:enlace").map(i => i.id), ["2"]);
    assert.deepEqual(C.searchClips(items, "tipo:imagen").map(i => i.id), ["4"]);
    assert.deepEqual(C.searchClips(items, "fijados").map(i => i.id), ["3"]);
    assert.deepEqual(C.searchClips(items, "ventas -compras").map(i => i.id), ["1", "2"]);
    assert.deepEqual(C.searchClips(items, '"de ventas"').map(i => i.id), ["1"]);
});

test("searchClips por fecha usa la hora de primera vista; sin fecha conocida no aparece", () => {
    const now = new Date(2026, 11, 17, 15, 0).getTime();
    const day = 86400000;
    const items = [
        { id: "a", preview: "hoy", ts: now - 1000 },
        { id: "b", preview: "ayer", ts: now - day },
        { id: "c", preview: "hace un mes", ts: now - 40 * day },
        { id: "d", preview: "sin fecha", ts: 0 }
    ];
    assert.deepEqual(C.searchClips(items, "fecha:hoy", now).map(i => i.id), ["a"]);
    assert.deepEqual(C.searchClips(items, "fecha:ayer", now).map(i => i.id), ["b"]);
    assert.deepEqual(C.searchClips(items, "fecha:semana", now).map(i => i.id), ["a", "b"]);
    assert.deepEqual(C.searchClips(items, "fecha:2026-12-17", now).map(i => i.id), ["a"]);
    assert.deepEqual(C.searchClips(items, "fecha:nolose", now), []);
});

test("dateRange cubre hoy, ayer, semana, mes y fechas AAAA-MM-DD", () => {
    const now = new Date(2026, 11, 17, 9, 30).getTime();
    const [t0, t1] = C.dateRange("hoy", now);
    assert.equal(new Date(t0).getHours(), 0);
    assert.equal(new Date(t1).getHours(), 0);
    assert.equal(new Date(t1).getDate(), 18, "el fin de hoy es la medianoche del día siguiente");
    const [a0, a1] = C.dateRange("ayer", now);
    assert.equal(a1, t0);
    assert.equal(new Date(a0).getDate(), 16);
    const [s0, s1] = C.dateRange("semana", now);
    assert.equal(new Date(s0).getDate(), 11);
    assert.equal(s1, t1);
    const [d0, d1] = C.dateRange("2026-12-17", now);
    assert.equal(d0, t0);
    assert.equal(d1, t1);
    assert.equal(C.dateRange("2026-02-30", now), null, "fecha inexistente");
    assert.equal(C.dateRange("basura", now), null);
});

test("stampSeen: la primera carga marca 0 (antiguo), lo nuevo se marca con la hora actual, y se limpian ids que ya no existen", () => {
    const first = C.stampSeen({}, ["1", "2"], 500);
    assert.deepEqual(first, { "1": 0, "2": 0 });
    const next = C.stampSeen(first, ["2", "3"], 900);
    assert.deepEqual(next, { "2": 0, "3": 900 });
});

test("appExcluded ignora mayúsculas y vacíos; validName limita la longitud", () => {
    assert.equal(C.appExcluded("KeePassXC", ["keepassxc"]), true);
    assert.equal(C.appExcluded("", ["keepassxc"]), false);
    assert.equal(C.appExcluded("firefox", ["", " "]), false);
    assert.equal(C.validName("  "), false);
    assert.equal(C.validName("x".repeat(61)), false);
    assert.equal(C.validName("Contraseña del Wi-Fi"), true);
});

// ───────────── clipsync.sh de verdad (con fakes en PATH temporal) ─────────────

// Dos equipos simulados A y B. Fake wl-paste: sin --watch imprime el portapapeles del equipo; con --watch
// ejecuta el comando una vez con ese contenido (un evento de copia). Fake kdeconnect-cli: registra el envío
// y entrega de forma asíncrona (como la red real): escribe el portapapeles del destino y lanza su vigilante.
const FAKE_WLPASTE = `#!/bin/sh
f="$FAKE_ROOT/machines/$FAKE_SELF/clipboard"
while [ $# -gt 0 ]; do
  if [ "$1" = "--watch" ]; then shift; "$@" < "$f"; exit $?; fi
  shift
done
cat "$f"
`;

const FAKE_KDECONNECT = `#!/bin/sh
dev=""; mode=""; val=""
while [ $# -gt 0 ]; do
  case "$1" in
    -d) dev="$2"; shift 2; continue ;;
    --send-clipboard) mode=clip; shift; continue ;;
    --share=*) mode=share; val="\${1#--share=}"; shift; continue ;;
    --share-text=*) mode=text; val="\${1#--share-text=}"; shift; continue ;;
    *) echo "fake kdeconnect: argumento no soportado: $1" >&2; exit 2 ;;
  esac
done
dst="\${dev#dev}"
[ -n "$dev" ] && [ -d "$FAKE_ROOT/machines/$dst" ] || { echo "fake kdeconnect: dispositivo desconocido: $dev" >&2; exit 1; }
printf '%s -> %s %s\\n' "$FAKE_SELF" "$dev" "$mode" >>"$FAKE_ROOT/sent.log"
case "$mode" in
  clip)
    cp "$FAKE_ROOT/machines/$FAKE_SELF/clipboard" "$FAKE_ROOT/machines/$dst/clipboard" ;;
  text)
    printf '%s' "$val" >"$FAKE_ROOT/machines/$dst/received-text" ;;
  share)
    printf '%s\\n' "$val" >>"$FAKE_ROOT/machines/$dst/received-files" ;;
esac
if [ "$mode" = "clip" ]; then
  ( env FAKE_SELF="$dst" CLIPSYNC_STATE_DIR="$FAKE_ROOT/machines/$dst/state" CLIPSYNC_DEVICES="dev$FAKE_SELF" CLIPSYNC_APP=test \\
      sh "$FAKE_CLIPSYNC" watch ) </dev/null >/dev/null 2>&1 9>&- &
fi
exit 0
`;

function makeWorld(names = ["A", "B"]) {
    const root = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), "continuity-test-"));
    const bin = path.join(root, "bin");
    fs.mkdirSync(bin);
    fs.writeFileSync(path.join(bin, "wl-paste"), FAKE_WLPASTE, { mode: 0o755 });
    fs.writeFileSync(path.join(bin, "kdeconnect-cli"), FAKE_KDECONNECT, { mode: 0o755 });
    for (const n of names) {
        const d = path.join(root, "machines", n);
        fs.mkdirSync(path.join(d, "state"), { recursive: true });
        fs.writeFileSync(path.join(d, "clipboard"), "");
    }
    fs.writeFileSync(path.join(root, "sent.log"), "");
    return { root, bin, names };
}

function envFor(w, self, extra = {}) {
    return {
        ...process.env,
        PATH: w.bin + ":" + process.env.PATH,
        FAKE_ROOT: w.root,
        FAKE_SELF: self,
        FAKE_CLIPSYNC: CLIP,
        XDG_CONFIG_HOME: path.join(w.root, "config"),
        CLIPSYNC_STATE_DIR: path.join(w.root, "machines", self, "state"),
        CLIPSYNC_DEVICES: "dev" + (self === "A" ? "B" : "A"),
        CLIPSYNC_APP: "test",
        CLIPSYNC_COOLDOWN: "0",
        ...extra
    };
}

// Un evento de copia en el equipo `self`: escribe su portapapeles y ejecuta `clipsync.sh watch` (wl-paste falso).
function copy(w, self, text, extra) {
    fs.writeFileSync(path.join(w.root, "machines", self, "clipboard"), text);
    return spawnSync("sh", [CLIP, "watch"], { env: envFor(w, self, extra), timeout: 10000, encoding: "utf8" });
}

// Espera a que no llegue ningún envío durante `quiet` ms (las entregas son asíncronas).
async function settle(w, quiet = 700, timeout = 15000) {
    const start = Date.now();
    let last = "", since = Date.now();
    while (Date.now() - start < timeout) {
        const now = fs.readFileSync(path.join(w.root, "sent.log"), "utf8");
        if (now !== last) { last = now; since = Date.now(); }
        else if (Date.now() - since >= quiet) return now.split("\n").filter(Boolean);
        await new Promise(r => setTimeout(r, 100));
    }
    throw new Error("no se estabilizó: " + fs.readFileSync(path.join(w.root, "sent.log"), "utf8"));
}

function stateLog(w, self) {
    const f = path.join(w.root, "machines", self, "state", "log");
    return fs.existsSync(f) ? fs.readFileSync(f, "utf8") : "";
}

test("clipsync: una copia llega al otro equipo y el eco vuelve una sola vez (sin rebote infinito)", async () => {
    const w = makeWorld();
    copy(w, "A", "hola desde A\n");
    const sent = await settle(w);
    assert.deepEqual(sent, ["A -> devB clip", "B -> devA clip"], "exactamente un envío y un eco");
    assert.match(stateLog(w, "A"), /dup /, "el eco llega a A y se descarta por hash");
    // Esperar más no genera nada nuevo.
    await new Promise(r => setTimeout(r, 1500));
    assert.equal((await settle(w, 300)).length, 2);
});

test("clipsync: copias nuevas siguen sincronizando tras el eco, y en ambos sentidos", async () => {
    const w = makeWorld();
    copy(w, "A", "primera");
    await settle(w);
    copy(w, "A", "segunda");
    let sent = await settle(w);
    assert.equal(sent.length, 4);
    copy(w, "B", "desde B");
    sent = await settle(w);
    assert.equal(sent.length, 6, "B envía a A y A hace un único eco a B");
    assert.equal(fs.readFileSync(path.join(w.root, "machines", "A", "clipboard"), "utf8"), "desde B");
});

test("clipsync: contenido con aspecto de contraseña, clave o tarjeta no se envía y no se registra en claro", async () => {
    const w = makeWorld();
    const secrets = ["password: hunter2hunter2", "-----BEGIN OPENSSH PRIVATE KEY-----\nQUJD\n-----END OPENSSH PRIVATE KEY-----", "4111 1111 1111 1111"];
    for (const s of secrets) copy(w, "A", s);
    assert.deepEqual(await settle(w), []);
    const log = stateLog(w, "A");
    assert.equal((log.match(/skip sensitive/g) || []).length, 3);
    assert.ok(!log.includes("hunter2") && !log.includes("PRIVATE") && !log.includes("4111"), "el registro no guarda el contenido");
    // Lo normal sí se envía.
    copy(w, "A", "nota normal");
    assert.deepEqual(await settle(w), ["A -> devB clip", "B -> devA clip"]);
});

test("clipsync: CLIPSYNC_FILTER=0 desactiva el filtro", async () => {
    const w = makeWorld();
    copy(w, "A", "password: hunter2hunter2", { CLIPSYNC_FILTER: "0" });
    assert.equal((await settle(w)).length, 2);
});

test("clipsync: no envía desde una aplicación excluida (gestor de contraseñas)", async () => {
    const w = makeWorld();
    copy(w, "A", "dato cualquiera", { CLIPSYNC_APP: "KeePassXC", CLIPSYNC_EXCLUDE_APPS: "keepassxc,bitwarden" });
    assert.deepEqual(await settle(w), []);
    assert.match(stateLog(w, "A"), /skip app/);
});

test("clipsync: tamaño máximo y binarios no se envían", async () => {
    const w = makeWorld();
    copy(w, "A", "x".repeat(40), { CLIPSYNC_MAX_BYTES: "16" });
    fs.writeFileSync(path.join(w.root, "machines", "A", "clipboard"), Buffer.from([0x61, 0x00, 0x62]));
    spawnSync("sh", [CLIP, "watch"], { env: envFor(w, "A"), timeout: 10000 });
    assert.deepEqual(await settle(w), []);
    assert.match(stateLog(w, "A"), /skip big/);
    assert.match(stateLog(w, "A"), /skip binary/);
});

test("clipsync: duplicados seguidos no se reenvían", async () => {
    const w = makeWorld();
    copy(w, "A", "igual");
    await settle(w);
    copy(w, "A", "igual");
    assert.equal((await settle(w)).length, 2);
    assert.match(stateLog(w, "A"), /dup /);
});

test("clipsync: la pausa de envío entre copias (CLIPSYNC_COOLDOWN) se respeta, y lo que cae dentro se descarta", async () => {
    const w = makeWorld();
    copy(w, "A", "primera", { CLIPSYNC_COOLDOWN: "30" });
    await settle(w);
    copy(w, "A", "segunda dentro de la pausa", { CLIPSYNC_COOLDOWN: "30" });
    assert.equal((await settle(w)).length, 2, "la segunda no sale");
    assert.match(stateLog(w, "A"), /skip cooldown/);
});

test("clipsync: texto por --share-text llega literal aunque tenga metacaracteres de shell", async () => {
    const w = makeWorld();
    const text = "$(touch pwned) `id` 'comillas' --opcion";
    copy(w, "A", text, { CLIPSYNC_METHOD: "text" });
    await settle(w);
    assert.equal(fs.readFileSync(path.join(w.root, "machines", "B", "received-text"), "utf8"), text);
    assert.equal(fs.existsSync(path.join(w.root, "pwned")), false);
});

test("clipsync: sin kdeconnect-cli o wl-paste el watch falla con mensaje, no en silencio", () => {
    const w = makeWorld();
    const r = spawnSync("sh", [CLIP, "watch"], { env: { ...envFor(w, "A"), PATH: "/usr/bin:/bin" }, encoding: "utf8" });
    assert.notEqual(r.status, 0);
    assert.match(r.stderr, /Falta/);
});

test("clipsync check: el modo check coincide con el fixture", () => {
    for (const c of FIXTURE) {
        const r = spawnSync("sh", [CLIP, "check"], { input: c.text, encoding: "utf8" });
        assert.equal(r.status === 0, c.sensitive, `${c.why}: ${JSON.stringify(c.text)}`);
    }
});

test("clipsync: pausa por variable y por fichero del usuario: no envía, y no marca el contenido como visto", async () => {
    const w = makeWorld();
    copy(w, "A", "durante la pausa", { CLIPSYNC_PAUSED: "1" });
    assert.deepEqual(await settle(w), []);
    assert.match(stateLog(w, "A"), /skip paused/);
    // Pausa del usuario (fichero): mismo efecto.
    const cfg = path.join(w.root, "config", "hyprintosh");
    fs.mkdirSync(cfg, { recursive: true });
    fs.writeFileSync(path.join(cfg, "clipsync.paused"), "");
    copy(w, "A", "también en pausa");
    assert.deepEqual(await settle(w), []);
    // Al reanudar, lo copiado durante la pausa se envía al volver a copiarlo (no quedó como "último visto").
    fs.unlinkSync(path.join(cfg, "clipsync.paused"));
    copy(w, "A", "durante la pausa");
    assert.equal((await settle(w)).length, 2);
});
