// Pruebas de la lógica del bloqueo (shell/modules/lock/lock.js). Ejecutar: node --test tests/
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "..", "shell", "modules", "lock", "lock.js"), "utf8").replace(".pragma library", "");
const L = new Function(src + `
return { MAX_FAILS, BASE_WAIT_MS, MAX_WAIT_MS, newState, waitFor, onFail, onSuccess, remainingMs, isLocked, message, describe };
`)();

test("cuatro fallos no bloquean; el quinto bloquea 30 s", () => {
    let s = L.newState();
    const t0 = 1000000;
    for (let i = 1; i <= 4; i++) {
        s = L.onFail(s, t0);
        assert.equal(L.isLocked(s, t0), false, "fallo " + i);
    }
    s = L.onFail(s, t0);
    assert.equal(s.fails, 5);
    assert.equal(L.remainingMs(s, t0), 30000);
    assert.equal(L.isLocked(s, t0 + 29999), true);
    assert.equal(L.isLocked(s, t0 + 30000), false);
});

test("la espera se duplica tras cada fallo y tiene tope de 15 min", () => {
    assert.equal(L.waitFor(4), 0);
    assert.equal(L.waitFor(5), 30000);
    assert.equal(L.waitFor(6), 60000);
    assert.equal(L.waitFor(7), 120000);
    assert.equal(L.waitFor(8), 240000);
    assert.equal(L.waitFor(9), 480000);
    assert.equal(L.waitFor(10), 900000);
    assert.equal(L.waitFor(50), 900000);
    assert.equal(L.waitFor(5000), 900000);
});

test("tras expirar la espera, un nuevo fallo vuelve a bloquear con el doble", () => {
    let s = L.newState();
    for (let i = 0; i < 5; i++) s = L.onFail(s, 0);
    const later = 31000;
    assert.equal(L.isLocked(s, later), false);
    s = L.onFail(s, later);
    assert.equal(L.remainingMs(s, later), 60000);
});

test("un acierto reinicia el contador", () => {
    let s = L.newState();
    for (let i = 0; i < 3; i++) s = L.onFail(s, 0);
    s = L.onSuccess();
    assert.deepEqual(s, { fails: 0, lockedUntil: 0 });
    s = L.onFail(s, 0);
    assert.equal(s.fails, 1);
});

test("el estado de entrada no se modifica", () => {
    const s = L.newState();
    const n = L.onFail(s, 5);
    assert.equal(s.fails, 0);
    assert.equal(n.fails, 1);
});

test("mensajes en español según el estado", () => {
    let s = L.newState();
    assert.equal(L.message(s, 0), "");
    s = L.onFail(s, 0);
    assert.equal(L.message(s, 0), "Contraseña incorrecta.");
    for (let i = 0; i < 4; i++) s = L.onFail(s, 0);
    assert.equal(L.message(s, 0), "Demasiados intentos. Espera 30 s.");
    assert.equal(L.message(s, 30001), "Contraseña incorrecta.");
});

test("remainingMs nunca es negativo", () => {
    assert.equal(L.remainingMs(L.newState(), 99999), 0);
});
