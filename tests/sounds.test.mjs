// Pruebas de la lógica de sonidos (shell/services/sounds.js). Ejecutar: node --test tests/
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "..", "shell", "services", "sounds.js"), "utf8").replace(".pragma library", "");
const S = new Function(src + `
return { EVENTS, eventNames, parseEvent, breaksDnd, soundCandidates, choosePlayer, playCommand, admit, record, newState, FIND_SCRIPT };
`)();

test("hay diez eventos y cada uno tiene archivo .oga y nombre", () => {
    const names = S.eventNames();
    assert.deepEqual(names.sort(), ["battery-low", "device", "error", "lock", "login", "notification", "reminder", "screenshot", "trash", "volume"]);
    for (const n of names) {
        assert.match(S.EVENTS[n].file, /\.oga$/);
        assert.ok(S.EVENTS[n].label.length > 0);
    }
});

test("parseEvent acepta mayúsculas y espacios y rechaza lo desconocido", () => {
    assert.equal(S.parseEvent("login"), "login");
    assert.equal(S.parseEvent("  LOGIN "), "login");
    assert.equal(S.parseEvent("battery-low"), "battery-low");
    assert.equal(S.parseEvent("nope"), null);
    assert.equal(S.parseEvent(""), null);
    assert.equal(S.parseEvent(undefined), null);
    assert.equal(S.parseEvent("__proto__"), null);
    assert.equal(S.parseEvent("constructor"), null);
});

test("No molestar: solo error y batería baja suenan", () => {
    assert.equal(S.breaksDnd("error"), true);
    assert.equal(S.breaksDnd("battery-low"), true);
    assert.equal(S.breaksDnd("notification"), false);
    assert.equal(S.breaksDnd("reminder"), false);
    assert.equal(S.breaksDnd("bogus"), false);
});

test("las rutas candidatas siguen el orden de las carpetas y quitan la barra final", () => {
    assert.deepEqual(S.soundCandidates("login", ["/a/", "/b"]),
        ["/a/desktop-login.oga", "/b/desktop-login.oga"]);
    assert.deepEqual(S.soundCandidates("nope", ["/a"]), []);
});

test("elige el reproductor por preferencia: pw-play, paplay, ffplay", () => {
    assert.equal(S.choosePlayer({ "pw-play": true, paplay: true, ffplay: true }), "pw-play");
    assert.equal(S.choosePlayer({ paplay: true, ffplay: true }), "paplay");
    assert.equal(S.choosePlayer({ ffplay: true }), "ffplay");
    assert.equal(S.choosePlayer({ ffplay: false }), null);
    assert.equal(S.choosePlayer({}), null);
    assert.equal(S.choosePlayer(undefined), null);
});

test("las órdenes de reproducción van como argv y el volumen se traduce a cada reproductor", () => {
    assert.deepEqual(S.playCommand("pw-play", "/x y/a.oga", 0.5), ["pw-play", "--volume=0.50", "/x y/a.oga"]);
    assert.deepEqual(S.playCommand("paplay", "/a.oga", 0.5), ["paplay", "--volume=32768", "/a.oga"]);
    assert.deepEqual(S.playCommand("ffplay", "/a.oga", 0.6),
        ["ffplay", "-nodisp", "-autoexit", "-loglevel", "error", "-volume", "60", "/a.oga"]);
});

test("el volumen se limita a 0..1", () => {
    assert.deepEqual(S.playCommand("pw-play", "/a.oga", 1.7), ["pw-play", "--volume=1.00", "/a.oga"]);
    assert.deepEqual(S.playCommand("pw-play", "/a.oga", -3), ["pw-play", "--volume=0.00", "/a.oga"]);
    assert.deepEqual(S.playCommand("paplay", "/a.oga", "abc"), ["paplay", "--volume=0", "/a.oga"]);
});

test("un reproductor desconocido es un error, no un silencio", () => {
    assert.throws(() => S.playCommand("sox", "/a.oga", 0.5), /reproductor desconocido/);
});

test("anti-solapado: no repite el mismo evento en menos de 300 ms", () => {
    let st = S.newState();
    assert.equal(S.admit(st, "notification", 1000, false, false).action, "play");
    st = S.record(st, "notification", 1000);
    assert.equal(S.admit(st, "notification", 1200, false, false).action, "drop");
    assert.equal(S.admit(st, "notification", 1300, false, false).action, "play");
    // Otro evento no está afectado por la pausa del primero.
    assert.equal(S.admit(st, "trash", 1100, false, false).action, "play");
});

test("anti-solapado: con otro sonido en curso se descarta lo normal y se interrumpe lo urgente", () => {
    const st = S.newState();
    assert.equal(S.admit(st, "notification", 0, true, false).action, "drop");
    assert.equal(S.admit(st, "error", 0, true, true).action, "preempt");
    assert.equal(S.admit(st, "error", 0, true, false).action, "drop", "un error sin urgencia no interrumpe");
});

test("admit rechaza eventos desconocidos y no toca el estado", () => {
    const st = S.newState();
    const r = S.admit(st, "bogus", 0, false, false);
    assert.equal(r.action, "drop");
    assert.deepEqual(st.lastAt, {});
});

test("record guarda el instante del último sonido de cada evento", () => {
    const st = S.record(S.newState(), "trash", 42);
    assert.equal(st.lastAt.trash, 42);
});

test("el script de búsqueda recibe el nombre como parámetro, no dentro del texto", () => {
    assert.ok(S.FIND_SCRIPT.includes('name="$1"'));
    assert.ok(!S.FIND_SCRIPT.includes("desktop-login"));
});
