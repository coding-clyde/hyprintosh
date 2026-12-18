// Pruebas del intérprete del asistente (shell/services/assistant.js). Ejecutar: node --test tests/assistant.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const load = (f) => fs.readFileSync(path.join(here, "..", "shell", "services", f), "utf8").replace(".pragma library", "");
const AS = new Function(load("assistant.js") + `
return { PERMISSION_CATEGORIES, DEFAULT_PERMISSIONS, fold, numberIn, plan, check, parseDdg, ddgApiUrl, webSearchUrl };
`)();
const A = new Function(load("actions.js") + `
return { validateList, describe, riskOf, categoryOf };
`)();

// Frase -> comprobación de su plan. Cada caso verifica tipo, y en acciones el tipo y el valor clave.
const cases = [
    ["abre firefox", "actions", { type: "openApp", app: "firefox" }],
    ["Abre Firefox", "actions", { type: "openApp", app: "Firefox" }],
    ["abre el navegador", "actions", { type: "openApp", app: "navegador" }],
    ["open firefox", "actions", { type: "openApp", app: "firefox" }],
    ["abre https://example.org", "actions", { type: "openUrl", url: "https://example.org" }],
    ["abre www.example.org", "actions", { type: "openUrl", url: "https://www.example.org" }],
    ["abre ~/Documentos/notas.md", "actions", { type: "openFile", path: "~/Documentos/notas.md" }],
    ["abre descargas", "actions", { type: "openFile", path: "~/Descargas" }],
    ["pon el volumen al 40", "actions", { type: "volume", mode: "set", value: 40 }],
    ["pon el volumen al 40%", "actions", { type: "volume", mode: "set", value: 40 }],
    ["set volume to 25", "actions", { type: "volume", mode: "set", value: 25 }],
    ["sube el volumen", "actions", { type: "volume", mode: "up", value: 10 }],
    ["baja el volumen 15", "actions", { type: "volume", mode: "down", value: 15 }],
    ["silencia", "actions", { type: "volume", mode: "mute" }],
    ["quita el silencio", "actions", { type: "volume", mode: "unmute" }],
    ["pon el brillo al 30", "actions", { type: "brightness", mode: "set", value: 30 }],
    ["baja el brillo", "actions", { type: "brightness", mode: "down", value: 10 }],
    ["activa no molestar", "actions", { type: "dnd", mode: "on" }],
    ["desactiva no molestar", "actions", { type: "dnd", mode: "off" }],
    ["turn on do not disturb", "actions", { type: "dnd", mode: "on" }],
    ["modo juego", "actions", { type: "mode", name: "game" }],
    ["activa el modo presentación", "actions", { type: "mode", name: "presentation" }],
    ["sal del modo juego", "actions", { type: "mode", name: "off" }],
    ["modo oscuro", "actions", { type: "theme", mode: "dark" }],
    ["tema claro", "actions", { type: "theme", mode: "light" }],
    ["pon la ventana a la izquierda", "actions", { type: "snap", position: "left" }],
    ["maximiza la ventana", "actions", { type: "snap", position: "maximize" }],
    ["bloquea la pantalla", "actions", { type: "lock" }],
    ["pausa la música", "actions", { type: "media", cmd: "pause" }],
    ["captura de pantalla", "actions", { type: "panel", name: "screenshot" }],
    ["notifica reunión en cinco minutos", "actions", { type: "notify", body: "reunión en cinco minutos" }],
    ["recuérdame mañana a las 9 llamar a Ana", "reminder", null],
    ["busca archivos sobre facturas", "files", null],
    ["qué es un agujero negro", "web", null],
    ["busca gatos en internet", "web", null],
    ["what is a black hole", "web", null],
    ["hola", "reply", null],
    ["ayuda", "reply", null],
    ["xyzzy frase sin sentido", "unknown", null]
];

test("hay al menos 30 frases de prueba (con las del encargo)", () => {
    assert.ok(cases.length >= 30, "casos: " + cases.length);
    const phrases = cases.map(c => c[0]);
    for (const p of ["abre firefox", "pon el volumen al 40", "activa no molestar", "modo juego",
        "recuérdame mañana a las 9 llamar a Ana", "busca archivos sobre facturas", "qué es un agujero negro", "captura de pantalla"]) {
        assert.ok(phrases.includes(p), "falta " + p);
    }
});

for (const [phrase, kind, want] of cases) {
    test("«" + phrase + "» -> " + kind, () => {
        const p = AS.plan(phrase);
        assert.equal(p.ok, kind !== "unknown", "ok de " + phrase + ": " + p.reply);
        assert.equal(p.kind, kind);
        if (kind === "actions") {
            assert.equal(p.actions.length, 1);
            for (const k of Object.keys(want)) assert.deepEqual(p.actions[0][k], want[k], k);
            assert.deepEqual(A.validateList(p.actions), [], "la acción debe pasar la validación de actions.js");
            assert.ok(p.summary.length > 0);
        }
        if (kind === "reminder") assert.equal(p.text, "mañana a las 9 llamar a Ana");
        if (kind === "files") assert.equal(p.query, phrase === "busca archivos sobre facturas" ? "facturas" : p.query);
        if (kind === "web") assert.ok(p.query.length > 0);
    });
}

test("búsqueda de archivos extrae el término", () => {
    assert.equal(AS.plan("busca archivos sobre facturas").query, "facturas");
    assert.equal(AS.plan("busca documentos que contengan presupuesto 2026").query, "presupuesto 2026");
    assert.equal(AS.plan("search files about invoices").query, "invoices");
    assert.equal(AS.plan("busca archivos").ok, false);
});

test("búsqueda web extrae la consulta limpia", () => {
    assert.equal(AS.plan("busca gatos en internet").query, "gatos");
    assert.equal(AS.plan("qué es un agujero negro").query, "qué es un agujero negro");
});

test("órdenes sin dato piden aclaración en vez de adivinar", () => {
    assert.equal(AS.plan("pon el volumen").ok, false);
    assert.match(AS.plan("pon el brillo").reply, /porcentaje/);
    assert.equal(AS.plan("recuérdame").ok, false);
});

test("apagar, reiniciar, instalar y ejecutar exigen confirmación y categoría commands", () => {
    for (const phrase of ["apaga", "reinicia", "instala htop", "ejecuta ls -la"]) {
        const p = AS.plan(phrase);
        assert.equal(p.kind, "actions", phrase);
        assert.equal(p.category, "commands", phrase);
        assert.equal(p.confirm, true, phrase);
        assert.equal(p.risk, "danger", phrase);
        assert.deepEqual(A.validateList(p.actions), [], phrase);
    }
    assert.equal(AS.plan("apaga").actions[0].cmd, "systemctl poweroff");
    assert.equal(AS.plan("instala htop").actions[0].cmd, "kitty -- sudo pacman -S htop");
});

test("instalar rechaza nombres con caracteres peligrosos", () => {
    const p = AS.plan("instala htop;rm");
    assert.equal(p.ok, false, "no debe generar comando");
    assert.equal(AS.plan("instala ../../etc").ok, false);
});

test("ejecutar comando deja el texto como argv (sin sh -c)", () => {
    const p = AS.plan("ejecuta ls -la $HOME");
    assert.equal(p.actions[0].shell, false);
    assert.equal(p.actions[0].cmd, "ls -la $HOME");
});

test("check: permisos por categoría y confirmación obligatoria", () => {
    assert.deepEqual(AS.check(AS.plan("abre firefox"), {}), { allowed: true, needsConfirm: false, reason: "" });
    const apaga = AS.check(AS.plan("apaga"), {});
    assert.equal(apaga.allowed, false, "commands está desactivado por defecto");
    assert.match(apaga.reason, /Permiso desactivado/);
    const conPermiso = AS.check(AS.plan("apaga"), { commands: true });
    assert.equal(conPermiso.allowed, true);
    assert.equal(conPermiso.needsConfirm, true);
    assert.equal(AS.check(AS.plan("abre firefox"), { apps: false }).allowed, false);
    assert.equal(AS.check(AS.plan("recuérdame mañana a las 9 llamar"), { reminders: false }).allowed, false);
    assert.equal(AS.check(AS.plan("busca archivos sobre facturas"), { search: false }).allowed, false);
    assert.equal(AS.check(AS.plan("hola"), { system: false }).allowed, true, "respuestas siempre permitidas");
    assert.equal(AS.check(AS.plan("xyz nada"), {}).allowed, false);
    assert.equal(AS.check(null, {}).allowed, false);
});

test("check sin permisos guardados usa los valores por defecto", () => {
    assert.equal(AS.check(AS.plan("pon el volumen al 40"), undefined).allowed, true);
    assert.equal(AS.check(AS.plan("apaga"), undefined).allowed, false);
});

test("check: una acción de riesgo alto necesita confirmación aunque el permiso esté activo", () => {
    const r = AS.check(AS.plan("reinicia"), { commands: true });
    assert.equal(r.needsConfirm, true);
    assert.equal(AS.check(AS.plan("abre firefox"), {}).needsConfirm, false);
});

test("parseDdg usa AbstractText y cae a RelatedTopics", () => {
    assert.deepEqual(AS.parseDdg({ Heading: "Agujero negro", AbstractText: "Región del espacio…", AbstractURL: "https://es.wikipedia.org/wiki/Agujero_negro" }),
        { title: "Agujero negro", text: "Región del espacio…", url: "https://es.wikipedia.org/wiki/Agujero_negro" });
    assert.deepEqual(AS.parseDdg({ AbstractText: "", RelatedTopics: [{ Text: "Tema", FirstURL: "https://duckduckgo.com/x" }] }),
        { title: "", text: "Tema", url: "https://duckduckgo.com/x" });
    assert.equal(AS.parseDdg({ AbstractText: "", AbstractURL: "javascript:alert(1)", RelatedTopics: [] }), null);
    assert.equal(AS.parseDdg({ AbstractText: "" }), null);
    assert.equal(AS.parseDdg(null), null);
    assert.equal(AS.parseDdg({ AbstractText: "x", AbstractURL: "javascript:1" }).url, "");
});

test("URLs de consulta codifican la búsqueda", () => {
    assert.equal(AS.ddgApiUrl("agujero negro & más"), "https://api.duckduckgo.com/?q=agujero%20negro%20%26%20m%C3%A1s&format=json&no_html=1");
    assert.equal(AS.webSearchUrl("a b"), "https://duckduckgo.com/?q=a%20b");
});

test("fold quita tildes y signos; numberIn lee el primer número", () => {
    assert.equal(AS.fold("¿Qué es, Ñandú?"), "que es ñandu".replace("ñ", "n"));
    assert.equal(AS.numberIn("sube 15 puntos 3"), 15);
    assert.equal(AS.numberIn("sin cifras"), null);
});

test("las categorías de permisos cubren todas las que usa el intérprete", () => {
    const cats = AS.PERMISSION_CATEGORIES.map(c => c.value);
    for (const p of ["abre firefox", "pon el volumen al 40", "captura de pantalla", "recuérdame mañana a las 9 llamar", "busca gatos en internet", "apaga"]) {
        assert.ok(cats.includes(AS.plan(p).category), p);
    }
});
