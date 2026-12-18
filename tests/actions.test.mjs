// Pruebas del vocabulario de acciones (shell/services/actions.js). Ejecutar: node --test tests/actions.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "..", "shell", "services", "actions.js"), "utf8").replace(".pragma library", "");
const A = new Function(src + `
return { PANELS, SNAP_POSITIONS, CATALOG, MAX_ACTIONS, types, spec, defaults, fieldVisible, categoryOf, riskOf,
  validate, validateList, shellSplit, expandHome, evalCondition, after, pickDevice, describe, choices };
`)();

const ctx = { onBattery: false, batteryPct: 80, hour: 12, minute: 0, weekday: 3, dnd: false, mode: "off", ssid: "", activeClass: "" };

test("hay 22 tipos, cada uno con catálogo, categoría válida y riesgo válido", () => {
    const list = A.types();
    assert.equal(list.length, 22);
    assert.equal(new Set(list).size, 22);
    const cats = ["system", "apps", "windows", "devices", "commands"];
    for (const t of list) {
        const s = A.spec(t);
        assert.ok(s, "falta catálogo para " + t);
        assert.ok(cats.includes(s.category), t + " categoría " + s.category);
        assert.ok(["low", "medium", "danger"].includes(s.risk), t + " riesgo " + s.risk);
        assert.ok(s.label.length > 0 && s.icon.length > 0, t);
    }
    assert.deepEqual(A.types().sort(), Object.keys(A.CATALOG).sort());
});

test("riesgo: ejecutar comando es peligroso, abrir app es bajo, tipo desconocido es peligroso", () => {
    assert.equal(A.riskOf({ type: "command" }), "danger");
    assert.equal(A.riskOf({ type: "openApp" }), "low");
    assert.equal(A.riskOf({ type: "kdeText" }), "medium");
    assert.equal(A.riskOf({ type: "inventado" }), "danger");
    assert.equal(A.riskOf(null), "danger");
    assert.equal(A.categoryOf({ type: "volume" }), "system");
    assert.equal(A.categoryOf({ type: "inventado" }), null);
});

test("defaults devuelve los valores por defecto de cada campo", () => {
    assert.deepEqual(A.defaults("volume"), { type: "volume", mode: "set", value: 50 });
    assert.deepEqual(A.defaults("openUrl"), { type: "openUrl", url: "https://" });
    assert.equal(A.defaults("nada"), null);
    for (const t of A.types()) {
        const d = A.defaults(t);
        assert.equal(d.type, t);
        assert.equal(A.validate(d) === null || typeof A.validate(d) === "string", true);
    }
});

test("fieldVisible respeta showIf", () => {
    const vol = A.CATALOG.volume.fields.find(f => f.key === "value");
    assert.equal(A.fieldVisible(vol, { mode: "set" }), true);
    assert.equal(A.fieldVisible(vol, { mode: "mute" }), false);
    const cond = A.CATALOG.if.fields.find(f => f.key === "condValue");
    assert.equal(A.fieldVisible(cond, { condKind: "onBattery" }), false);
    assert.equal(A.fieldVisible(cond, { condKind: "wifi" }), true);
});

test("validate acepta acciones por defecto razonables", () => {
    assert.equal(A.validate({ type: "openApp", app: "firefox" }), null);
    assert.equal(A.validate({ type: "openUrl", url: "https://example.org/a?b=1" }), null);
    assert.equal(A.validate({ type: "openUrl", url: "mailto:ana@example.org" }), null);
    assert.equal(A.validate({ type: "volume", mode: "set", value: 40 }), null);
    assert.equal(A.validate({ type: "volume", mode: "mute" }), null);
    assert.equal(A.validate({ type: "brightness", mode: "down", value: 10 }), null);
    assert.equal(A.validate({ type: "snap", position: "third-center" }), null);
    assert.equal(A.validate({ type: "snap", position: "grid:3x2:1,0:2,1" }), null);
    assert.equal(A.validate({ type: "power", profile: "performance" }), null);
    assert.equal(A.validate({ type: "lock" }), null);
    assert.equal(A.validate({ type: "wait", seconds: 0 }), null);
    assert.equal(A.validate({ type: "if", condKind: "timeBetween", condValue: "22:00-07:00", then: 2 }), null);
});

test("validate rechaza entradas no válidas con mensaje en español", () => {
    assert.match(A.validate(null), /no válida/);
    assert.match(A.validate({ type: "borrarTodo" }), /desconocido/);
    assert.match(A.validate({ type: "openApp", app: "  " }), /Falta la aplicación/);
    assert.match(A.validate({ type: "openUrl", url: "javascript:alert(1)" }), /http/);
    assert.match(A.validate({ type: "openUrl", url: "file:///etc/passwd" }), /http/);
    assert.match(A.validate({ type: "volume", mode: "set", value: 101 }), /0 a 100/);
    assert.match(A.validate({ type: "volume", mode: "explota" }), /desconocida/);
    assert.match(A.validate({ type: "brightness", mode: "set", value: 0 }), /1 a 100/);
    assert.match(A.validate({ type: "panel", name: "rm -rf" }), /Panel desconocido/);
    assert.match(A.validate({ type: "snap", position: "diagonal" }), /Snap desconocida/);
    assert.match(A.validate({ type: "wait", seconds: 99999 }), /0 a 3600/);
    assert.match(A.validate({ type: "sound", event: "../../x" }), /evento/);
    assert.match(A.validate({ type: "power", profile: "turbo" }), /energía/);
    assert.match(A.validate({ type: "media", cmd: "rm" }), /medios/);
    assert.match(A.validate({ type: "kdeText", text: "" }), /texto/);
});

test("validate: campos numéricos vacíos o nulos no pasan como 0", () => {
    assert.notEqual(A.validate({ type: "volume", mode: "set", value: "" }), null);
    assert.notEqual(A.validate({ type: "volume", mode: "set", value: null }), null);
    assert.notEqual(A.validate({ type: "volume", mode: "up" }), null);
    assert.notEqual(A.validate({ type: "wait", seconds: null }), null);
    assert.notEqual(A.validate({ type: "wait", seconds: "" }), null);
    assert.notEqual(A.validate({ type: "if", condKind: "onBattery", then: null }), null);
    assert.notEqual(A.validate({ type: "if", condKind: "onBattery", then: "" }), null);
    assert.equal(A.validate({ type: "wait", seconds: "5" }), null);
});

test("validate: comando con argumentos, comillas y argv vacío", () => {
    assert.equal(A.validate({ type: "command", cmd: "notify-send 'hola mundo'" }), null);
    assert.match(A.validate({ type: "command", cmd: "echo 'sin cerrar" }), /Comillas/);
    assert.match(A.validate({ type: "command", cmd: "   " }), /Falta el comando/);
    assert.match(A.validate({ type: "command", cmd: "" }), /Falta el comando/);
    // '' produce un primer argumento vacío: no es un programa ejecutable.
    assert.notEqual(A.validate({ type: "command", cmd: "''" }), null);
    assert.equal(A.validate({ type: "command", cmd: "echo $HOME | wc -l", shell: true }), null);
});

test("validate: condiciones", () => {
    assert.match(A.validate({ type: "if", condKind: "batteryBelow", condValue: "150", then: 1 }), /1 a 100/);
    assert.match(A.validate({ type: "if", condKind: "timeBetween", condValue: "25:00-07:00", then: 1 }), /22:00-07:00/);
    assert.match(A.validate({ type: "if", condKind: "weekday", condValue: "8", then: 1 }), /1 al 7/);
    assert.equal(A.validate({ type: "if", condKind: "weekday", condValue: "1, 2,6", then: 1 }), null);
    assert.match(A.validate({ type: "if", condKind: "wifi", condValue: "", then: 1 }), /Falta el valor/);
    assert.match(A.validate({ type: "if", condKind: "magia", then: 1 }), /Condición desconocida/);
});

test("validateList devuelve índices y respeta el máximo", () => {
    const errs = A.validateList([{ type: "lock" }, { type: "openApp", app: "" }, { type: "wait", seconds: -1 }]);
    assert.deepEqual(errs.map(e => e.index), [1, 2]);
    assert.equal(A.validateList([{ type: "lock" }]).length, 0);
    assert.equal(A.validateList("no es lista")[0].index, -1);
    const many = Array.from({ length: A.MAX_ACTIONS + 1 }, () => ({ type: "lock" }));
    assert.equal(A.validateList(many)[0].index, -1);
    assert.equal(A.validateList(Array.from({ length: A.MAX_ACTIONS }, () => ({ type: "lock" }))).length, 0);
});

test("shellSplit: comillas simples, dobles, escapes y casos vacíos", () => {
    assert.deepEqual(A.shellSplit("notify-send 'Título largo' \"cuerpo con espacios\""), ["notify-send", "Título largo", "cuerpo con espacios"]);
    assert.deepEqual(A.shellSplit("echo a\\ b"), ["echo", "a b"]);
    assert.deepEqual(A.shellSplit("echo \"a\\\"b\""), ["echo", 'a"b']);
    assert.deepEqual(A.shellSplit("echo ''"), ["echo", ""]);
    assert.deepEqual(A.shellSplit("  ls   -la  "), ["ls", "-la"]);
    assert.deepEqual(A.shellSplit(""), []);
    assert.equal(A.shellSplit("echo \"abierta"), null);
    assert.equal(A.shellSplit("echo 'abierta"), null);
});

test("shellSplit no interpreta $, ~ ni * ni tuberías como shell", () => {
    assert.deepEqual(A.shellSplit("ls ~/docs/*.md $HOME"), ["ls", "~/docs/*.md", "$HOME"]);
    assert.deepEqual(A.shellSplit("cat a|b"), ["cat", "a|b"]);
});

test("expandHome expande ~ solo al inicio y sin HOME no toca nada", () => {
    assert.equal(A.expandHome("~", "/home/u"), "/home/u");
    assert.equal(A.expandHome("~/x/y", "/home/u"), "/home/u/x/y");
    assert.equal(A.expandHome("/tmp/~x", "/home/u"), "/tmp/~x");
    assert.equal(A.expandHome("~otro/x", "/home/u"), "~otro/x");
    assert.equal(A.expandHome("~/x", ""), "~/x");
});

test("evalCondition: batería, hora (con cruce de medianoche), día, wifi, DND, modo, app", () => {
    const c = (a, extra) => A.evalCondition(Object.assign({ type: "if" }, a), Object.assign({}, ctx, extra || {}));
    assert.equal(c({ condKind: "onBattery" }, { onBattery: true }), true);
    assert.equal(c({ condKind: "onBattery", negate: true }, { onBattery: true }), false);
    assert.equal(c({ condKind: "batteryBelow", condValue: "20" }, { batteryPct: 15 }), true);
    assert.equal(c({ condKind: "batteryBelow", condValue: "20" }, { batteryPct: 20 }), false);
    assert.equal(c({ condKind: "batteryBelow", condValue: "20" }, { batteryPct: -1 }), false, "sin batería no se cumple");
    assert.equal(c({ condKind: "timeBetween", condValue: "09:00-18:00" }, { hour: 12, minute: 30 }), true);
    assert.equal(c({ condKind: "timeBetween", condValue: "09:00-18:00" }, { hour: 18, minute: 0 }), false);
    assert.equal(c({ condKind: "timeBetween", condValue: "22:00-07:00" }, { hour: 23, minute: 0 }), true);
    assert.equal(c({ condKind: "timeBetween", condValue: "22:00-07:00" }, { hour: 6, minute: 59 }), true);
    assert.equal(c({ condKind: "timeBetween", condValue: "22:00-07:00" }, { hour: 12, minute: 0 }), false);
    assert.equal(c({ condKind: "timeBetween", condValue: "nope" }), false);
    assert.equal(c({ condKind: "weekday", condValue: "1,2,3,4,5" }, { weekday: 3 }), true);
    assert.equal(c({ condKind: "weekday", condValue: "6,7" }, { weekday: 3 }), false);
    assert.equal(c({ condKind: "wifi", condValue: "Casa" }, { ssid: "casa" }), true);
    assert.equal(c({ condKind: "wifi", condValue: "Casa" }, { ssid: "" }), false);
    assert.equal(c({ condKind: "dnd" }, { dnd: true }), true);
    assert.equal(c({ condKind: "mode", condValue: "game" }, { mode: "game" }), true);
    assert.equal(c({ condKind: "mode", condValue: "game" }, { mode: "presentation" }), false);
    assert.equal(c({ condKind: "appActive", condValue: "firefox" }, { activeClass: "Firefox" }), true);
    assert.equal(c({ condKind: "desconocida" }), false);
});

test("after: si se cumple avanza 1; si no, salta las acciones dependientes", () => {
    const list = [
        { type: "if", condKind: "onBattery", then: 2 },
        { type: "lock" }, { type: "lock" }, { type: "wait", seconds: 1 }
    ];
    assert.equal(A.after(list, 0, Object.assign({}, ctx, { onBattery: true })), 1);
    assert.equal(A.after(list, 0, ctx), 3);
    assert.equal(A.after([{ type: "if", condKind: "dnd", then: 0 }], 0, ctx), 1);
    assert.equal(A.after([{ type: "if", condKind: "dnd", then: 99 }], 0, ctx), 1 + 99, "then ya viene validado, pero no rompe");
});

test("pickDevice: vacío = primero emparejado y alcanzable; por id, nombre exacto o parcial", () => {
    const devs = [
        { id: "a1", name: "Pixel de Ana", paired: true, reachable: false },
        { id: "b2", name: "Galaxy", paired: true, reachable: true },
        { id: "c3", name: "Portátil", paired: false, reachable: true },
        { id: "d4", name: "Tablet", paired: true, reachable: true }
    ];
    assert.equal(A.pickDevice(devs, "").id, "b2");
    assert.equal(A.pickDevice(devs, "  ").id, "b2");
    assert.equal(A.pickDevice(devs, "d4").id, "d4");
    assert.equal(A.pickDevice(devs, "galaxy").id, "b2");
    assert.equal(A.pickDevice(devs, "tab").id, "d4");
    assert.equal(A.pickDevice(devs, "Portátil"), null, "no emparejado no se elige");
    assert.equal(A.pickDevice(devs, "Pixel"), null, "no alcanzable no se elige");
    assert.equal(A.pickDevice([], ""), null);
    assert.equal(A.pickDevice(undefined, ""), null);
});

test("pickDevice tolera dispositivos sin nombre", () => {
    assert.doesNotThrow(() => A.pickDevice([{ id: "x", paired: true, reachable: true }], "galaxy"));
    assert.equal(A.pickDevice([{ id: "x", paired: true, reachable: true }], "x").id, "x");
});

test("describe: texto en español para cada tipo y desconocido", () => {
    assert.equal(A.describe({ type: "volume", mode: "set", value: 40 }), "Volumen al 40 %");
    assert.equal(A.describe({ type: "dnd", mode: "toggle" }), "Alternar No molestar");
    assert.equal(A.describe({ type: "mode", name: "off" }), "Salir del modo juego/presentación");
    assert.equal(A.describe({ type: "snap", position: "top-left" }), "Ventana: Cuarto sup. izq.");
    assert.equal(A.describe({ type: "wait", seconds: 5 }), "Esperar 5 s");
    assert.equal(A.describe({ type: "if", condKind: "timeBetween", condValue: "22:00-07:00", negate: true, then: 2 }),
        "Si NO Hora entre (HH:MM-HH:MM) 22:00-07:00 → siguientes 2");
    assert.equal(A.describe({ type: "xx" }), "Acción desconocida");
    assert.equal(A.describe(null), "Acción desconocida");
    for (const t of A.types()) assert.equal(typeof A.describe(Object.assign(A.defaults(t))), "string");
});

test("choices convierte valores en opciones con texto y usa el valor si falta el texto", () => {
    assert.deepEqual(A.choices(["a", "b"], { a: "Uno" }), [{ value: "a", text: "Uno" }, { value: "b", text: "b" }]);
});
