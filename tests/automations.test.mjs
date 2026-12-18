// Pruebas de la lógica de automatizaciones (shell/services/automations.js). Ejecutar: node --test tests/automations.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "..", "shell", "services", "automations.js"), "utf8").replace(".pragma library", "");
const M = new Function(src + `
return { TRIGGERS, triggerTypes, sanitizeTrigger, normalize, validate, describeTrigger, daysText, minuteKey,
  parseWifi, parseClasses, initialState, evaluate, newId, move, moveAction, removeAction };
`)();

const noActions = () => [];
const okActions = list => list.map((a, i) => (a && a.type ? null : { index: i, error: "Acción no válida" })).filter(Boolean);
const act = [{ type: "lock" }];
const now = (hour, minute, weekday = 1, dateKey = "2026-12-18") => ({ hour, minute, weekday, dateKey });
const env = (over) => Object.assign({ ac: true, ssid: "", classes: [], devices: [] }, over || {});

test("hay siete tipos de disparador en orden", () => {
    assert.deepEqual(M.triggerTypes(), ["manual", "hora", "cargador", "wifi", "app", "dispositivo", "inicio"]);
});

test("sanitizeTrigger: cada tipo exige su dato", () => {
    assert.deepEqual(M.sanitizeTrigger({ tipo: "hora", hora: "9:05", dias: [5, 1, 1, 9] }), { tipo: "hora", hora: "09:05", dias: [1, 5] });
    assert.deepEqual(M.sanitizeTrigger({ tipo: "hora", hora: "07:30" }), { tipo: "hora", hora: "07:30", dias: [1, 2, 3, 4, 5, 6, 7] });
    assert.equal(M.sanitizeTrigger({ tipo: "hora", hora: "25:00" }), null);
    assert.equal(M.sanitizeTrigger({ tipo: "hora", hora: "10:00", dias: [] }), null);
    assert.equal(M.sanitizeTrigger({ tipo: "hora", hora: "10:00", dias: [0, 8] }), null);
    assert.deepEqual(M.sanitizeTrigger({ tipo: "cargador", evento: "conectar" }), { tipo: "cargador", evento: "conectar" });
    assert.equal(M.sanitizeTrigger({ tipo: "cargador", evento: "otra" }), null);
    assert.equal(M.sanitizeTrigger({ tipo: "wifi", ssid: "   " }), null);
    assert.deepEqual(M.sanitizeTrigger({ tipo: "wifi", ssid: " Casa " }), { tipo: "wifi", ssid: "Casa" });
    assert.equal(M.sanitizeTrigger({ tipo: "app" }), null);
    assert.equal(M.sanitizeTrigger({ tipo: "dispositivo" }), null);
    assert.deepEqual(M.sanitizeTrigger({ tipo: "inicio", extra: 1 }), { tipo: "inicio" });
    assert.equal(M.sanitizeTrigger({ tipo: "magia" }), null);
    assert.equal(M.sanitizeTrigger(null), null);
});

test("normalize: nombre recortado, disparador por defecto manual, acciones como lista", () => {
    const a = M.normalize({ id: "x", nombre: "  Trabajo  ", disparador: { tipo: "roto" }, acciones: act });
    assert.equal(a.nombre, "Trabajo");
    assert.deepEqual(a.disparador, { tipo: "manual" });
    assert.equal(a.trigValid, false);
    assert.equal(a.icono, "system-run");
    assert.equal(M.normalize({ nombre: "n".repeat(100), acciones: "no" }).acciones.length, 0);
    assert.equal(M.normalize(null), null);
    assert.equal(M.normalize("texto"), null);
});

test("validate: nombre, disparador, al menos una acción y errores de acciones", () => {
    const base = { id: "a", nombre: "Ok", disparador: { tipo: "manual" }, acciones: act };
    assert.equal(M.validate(base, okActions), null);
    assert.equal(M.validate(Object.assign({}, base, { nombre: " " }), okActions), "Falta el nombre");
    assert.equal(M.validate(Object.assign({}, base, { disparador: { tipo: "wifi" } }), okActions), "Disparador incompleto");
    assert.equal(M.validate(Object.assign({}, base, { acciones: [] }), okActions), "Añade al menos una acción");
    assert.match(M.validate(Object.assign({}, base, { acciones: [{ type: "lock" }, null] }), okActions), /Acción 2/);
    assert.match(M.validate(null, okActions), /no válida/);
    assert.equal(M.validate(base, noActions), null);
});

test("describeTrigger y daysText en español", () => {
    assert.equal(M.describeTrigger({ tipo: "hora", hora: "09:00", dias: [1, 2, 3, 4, 5] }), "A las 09:00 (lun–vie)");
    assert.equal(M.describeTrigger({ tipo: "hora", hora: "09:00", dias: [6, 7] }), "A las 09:00 (sáb y dom)");
    assert.equal(M.describeTrigger({ tipo: "hora", hora: "09:00", dias: [1, 3] }), "A las 09:00 (lun, mié)");
    assert.equal(M.daysText([1, 2, 3, 4, 5, 6, 7]), "todos los días");
    assert.equal(M.describeTrigger({ tipo: "cargador", evento: "desconectar" }), "Al desconectar el cargador");
    assert.equal(M.describeTrigger({ tipo: "wifi", ssid: "Casa" }), "Al conectar a «Casa»");
    assert.equal(M.describeTrigger({ tipo: "app", clase: "firefox" }), "Al abrir «firefox»");
    assert.equal(M.describeTrigger({ tipo: "inicio" }), "Al iniciar sesión");
    assert.equal(M.describeTrigger({ tipo: "manual" }), "Manual");
    assert.equal(M.describeTrigger(undefined), "Manual");
});

test("parseWifi lee el SSID activo y respeta los dos puntos escapados", () => {
    assert.equal(M.parseWifi("no:Vecino\nyes:Casa\nno:Otra"), "Casa");
    assert.equal(M.parseWifi("yes:Red\\:con\\:dos"), "Red:con:dos");
    assert.equal(M.parseWifi("no:A\nno:B"), "");
    assert.equal(M.parseWifi(""), "");
    assert.equal(M.parseWifi(undefined), "");
});

test("parseClasses lee clases únicas de hyprctl y tolera JSON roto", () => {
    assert.deepEqual(M.parseClasses('[{"class":"firefox"},{"class":"kitty"},{"class":"firefox"},{"title":"x"}]'), ["firefox", "kitty"]);
    assert.deepEqual(M.parseClasses("no es json"), []);
    assert.deepEqual(M.parseClasses('{"class":"x"}'), []);
    assert.deepEqual(M.parseClasses(""), []);
});

test("hora: dispara una vez por minuto y solo en los días marcados", () => {
    const autos = [M.normalize({ id: "a", nombre: "Mañana", disparador: { tipo: "hora", hora: "09:00", dias: [1, 2, 3, 4, 5] }, acciones: act })];
    let st = M.initialState();
    let r = M.evaluate(autos, st, env(), now(9, 0, 3));
    assert.equal(r.fire.length, 1);
    r = M.evaluate(autos, r.state, env(), now(9, 0, 3));      // segundo tick del mismo minuto
    assert.equal(r.fire.length, 0, "no repite en el mismo minuto");
    r = M.evaluate(autos, r.state, env(), now(9, 1, 3));
    assert.equal(r.fire.length, 0);
    r = M.evaluate(autos, r.state, env(), now(9, 0, 6, "2026-12-19"));  // sábado: no
    assert.equal(r.fire.length, 0);
    r = M.evaluate(autos, r.state, env(), now(9, 0, 1, "2026-12-21"));   // lunes siguiente: sí
    assert.equal(r.fire.length, 1);
});

test("cargador: dispara al cambiar, no en la primera lectura", () => {
    const autos = [
        M.normalize({ id: "c", nombre: "Enchufado", disparador: { tipo: "cargador", evento: "conectar" }, acciones: act }),
        M.normalize({ id: "d", nombre: "Batería", disparador: { tipo: "cargador", evento: "desconectar" }, acciones: act })
    ];
    let r = M.evaluate(autos, M.initialState(), env({ ac: false }), now(10, 0));
    assert.equal(r.fire.length, 0, "primera lectura: nada");
    r = M.evaluate(autos, r.state, env({ ac: true }), now(10, 0));
    assert.deepEqual(r.fire.map(a => a.id), ["c"]);
    r = M.evaluate(autos, r.state, env({ ac: true }), now(10, 0));
    assert.equal(r.fire.length, 0, "sin cambio no dispara");
    r = M.evaluate(autos, r.state, env({ ac: false }), now(10, 1));
    assert.deepEqual(r.fire.map(a => a.id), ["d"]);
});

test("wifi: dispara al pasar a esa red, no si ya estaba conectada", () => {
    const autos = [M.normalize({ id: "w", nombre: "Oficina", disparador: { tipo: "wifi", ssid: "Oficina" }, acciones: act })];
    let r = M.evaluate(autos, M.initialState(), env({ ssid: "Oficina" }), now(9, 0));
    assert.equal(r.fire.length, 0, "ya conectada al empezar: no");
    r = M.evaluate(autos, r.state, env({ ssid: "Casa" }), now(9, 1));
    assert.equal(r.fire.length, 0);
    r = M.evaluate(autos, r.state, env({ ssid: "oficina" }), now(9, 2));
    assert.equal(r.fire.length, 1, "compara sin distinguir mayúsculas");
    r = M.evaluate(autos, r.state, env({ ssid: "oficina" }), now(9, 3));
    assert.equal(r.fire.length, 0);
});

test("app: dispara cuando aparece la clase y no mientras siga abierta", () => {
    const autos = [M.normalize({ id: "f", nombre: "Firefox", disparador: { tipo: "app", clase: "firefox" }, acciones: act })];
    let r = M.evaluate(autos, M.initialState(), env({ classes: ["kitty"] }), now(9, 0));
    r = M.evaluate(autos, r.state, env({ classes: ["kitty", "firefox"] }), now(9, 1));
    assert.equal(r.fire.length, 1);
    r = M.evaluate(autos, r.state, env({ classes: ["kitty", "firefox"] }), now(9, 2));
    assert.equal(r.fire.length, 0);
    r = M.evaluate(autos, r.state, env({ classes: ["kitty"] }), now(9, 3));
    r = M.evaluate(autos, r.state, env({ classes: ["Firefox"] }), now(9, 4));
    assert.equal(r.fire.length, 1, "al volver a abrirla dispara otra vez");
});

test("dispositivo: dispara al pasar a alcanzable, por nombre", () => {
    const autos = [M.normalize({ id: "p", nombre: "Ana", disparador: { tipo: "dispositivo", nombre: "Pixel de Ana" }, acciones: act })];
    let r = M.evaluate(autos, M.initialState(), env({ devices: [] }), now(9, 0));
    r = M.evaluate(autos, r.state, env({ devices: ["Pixel de Ana"] }), now(9, 1));
    assert.equal(r.fire.length, 1);
    r = M.evaluate(autos, r.state, env({ devices: ["Pixel de Ana"] }), now(9, 2));
    assert.equal(r.fire.length, 0);
});

test("inicio: dispara una sola vez, en la primera lectura", () => {
    const autos = [M.normalize({ id: "i", nombre: "Arranque", disparador: { tipo: "inicio" }, acciones: act })];
    let r = M.evaluate(autos, M.initialState(), env(), now(8, 0));
    assert.equal(r.fire.length, 1);
    r = M.evaluate(autos, r.state, env(), now(8, 1));
    assert.equal(r.fire.length, 0);
});

test("manual nunca dispara solo", () => {
    const autos = [M.normalize({ id: "m", nombre: "Manual", disparador: { tipo: "manual" }, acciones: act })];
    let r = M.evaluate(autos, M.initialState(), env({ ac: true }), now(9, 0));
    r = M.evaluate(autos, r.state, env({ ac: false, ssid: "X", classes: ["y"] }), now(9, 1));
    assert.equal(r.fire.length, 0);
});

test("evaluate no repite una automatización si dos eventos coinciden en el mismo lote", () => {
    const autos = [M.normalize({ id: "z", nombre: "Doble", disparador: { tipo: "hora", hora: "09:00" }, acciones: act })];
    const r = M.evaluate(autos.concat(autos), M.initialState(), env(), now(9, 0));
    assert.equal(r.fire.length, 1);
});

test("newId evita colisiones", () => {
    const a = M.newId(1700000000000, []);
    assert.match(a, /^auto-/);
    assert.equal(M.newId(1700000000000, [a]) !== a, true);
    assert.notEqual(M.newId(1, ["auto-" + (1).toString(36)]), "auto-1");
});

test("move, moveAction y removeAction", () => {
    const l = [1, 2, 3];
    assert.deepEqual(M.move(l, 0, 1), [2, 1, 3]);
    assert.deepEqual(M.move(l, 2, -1), [1, 3, 2]);
    assert.deepEqual(M.move(l, 0, -1), [1, 2, 3], "no sale de la lista");
    assert.deepEqual(M.move(l, 2, 1), [1, 2, 3]);
    assert.deepEqual(l, [1, 2, 3], "no modifica el original");
    const auto = { id: "a", acciones: [{ n: 1 }, { n: 2 }] };
    assert.deepEqual(M.moveAction(auto, 0, 1).acciones.map(x => x.n), [2, 1]);
    assert.deepEqual(M.removeAction(auto, 0).acciones.map(x => x.n), [2]);
    assert.equal(auto.acciones.length, 2);
});

test("minuteKey es estable para el mismo minuto", () => {
    assert.equal(M.minuteKey(now(7, 5)), "2026-12-18 07:05");
});
