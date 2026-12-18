// Pruebas de la lógica de energía (shell/services/power.js). Ejecutar: node --test tests/
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const file = path.join(here, "..", "shell", "services", "power.js");
const src = fs.readFileSync(file, "utf8").replace(".pragma library", "");
const P = new Function(src + `
return { SCRIPT, LEVELS, HYST, parseSupplies, health, healthLabel, battery, plugged, estimateSeconds, formatDuration,
  checkAlerts, profileRule, critical, validThreshold, validProfile, thresholdPath, appendHistory, chartPoints };
`)();

// Batería de ejemplo: 50 Wh de diseño, 45 Wh de carga completa (90 % salud), 20 Wh ahora, 15 W de consumo.
const BAT = `== BAT0 type=Battery
status=Discharging
capacity=44
energy_now=20000000
energy_full=45000000
energy_full_design=50000000
power_now=15000000
cycle_count=321
charge_control_end_threshold=80
== AC type=Mains
online=0
`;

test("parseSupplies lee bloques y campos", () => {
    const s = P.parseSupplies(BAT);
    assert.equal(s.length, 2);
    assert.equal(s[0].name, "BAT0");
    assert.equal(s[0].type, "Battery");
    assert.equal(s[0].fields.energy_now, "20000000");
    assert.equal(s[1].fields.online, "0");
    assert.deepEqual(P.parseSupplies(""), []);
    assert.deepEqual(P.parseSupplies(undefined), []);
});

test("salud = capacidad completa / diseño, redondeada a 0,1 %", () => {
    assert.equal(P.health(45, 50), 90);
    assert.equal(P.health(47.123, 50), 94.2);
    assert.equal(P.health(null, 50), null);
    assert.equal(P.health(45, 0), null);
    assert.equal(P.healthLabel(92), "Buena");
    assert.equal(P.healthLabel(85), "Aceptable");
    assert.equal(P.healthLabel(70), "Degradada");
    assert.equal(P.healthLabel(null), "Desconocida");
});

test("battery() normaliza µWh, potencia y salud", () => {
    const b = P.battery(P.parseSupplies(BAT)[0]);
    assert.equal(b.percent, 44);
    assert.equal(b.nowWh, 20);
    assert.equal(b.fullWh, 45);
    assert.equal(b.designWh, 50);
    assert.equal(b.healthPct, 90);
    assert.equal(b.powerW, 15);
    assert.equal(b.cycles, 321);
    assert.equal(b.threshold, 80);
    assert.equal(P.battery(P.parseSupplies(BAT)[1]), null, "la red no es batería");
});

test("battery() usa carga*tensión si no hay energía; y porcentaje calculado si falta capacity", () => {
    const b = P.battery({ name: "BAT1", type: "Battery", fields: {
        status: "Charging", charge_now: "2000000", charge_full: "4500000", charge_full_design: "5000000",
        voltage_now: "10000000", current_now: "1000000" } });
    assert.equal(b.nowWh, 20);
    assert.equal(b.fullWh, 45);
    assert.equal(b.healthPct, 90);
    assert.equal(b.powerW, 10);
    assert.equal(b.percent, 44);
});

test("tiempo restante y hasta carga completa", () => {
    assert.equal(P.estimateSeconds(20, 45, 15, "Discharging"), 4800); // 20 Wh / 15 W = 1 h 20 min
    assert.equal(P.estimateSeconds(20, 45, 25, "Charging"), 3600); // (45-20) Wh / 25 W = 1 h
    assert.equal(P.estimateSeconds(20, 45, 0, "Discharging"), null);
    assert.equal(P.estimateSeconds(null, 45, 10, "Discharging"), null);
    assert.equal(P.estimateSeconds(20, 45, 10, "Full"), null);
    assert.equal(P.formatDuration(4800), "1 h 20 min");
    assert.equal(P.formatDuration(600), "10 min");
    assert.equal(P.formatDuration(null), "");
});

test("avisos al 20, 10 y 5 % una sola vez por nivel", () => {
    let f = {};
    let r = P.checkAlerts(22, "Discharging", f);
    assert.equal(r.fire, null);
    r = P.checkAlerts(19, "Discharging", r.fired);
    assert.equal(r.fire, 20);
    r = P.checkAlerts(18, "Discharging", r.fired);
    assert.equal(r.fire, null, "no repite el 20");
    r = P.checkAlerts(9, "Discharging", r.fired);
    assert.equal(r.fire, 10);
    r = P.checkAlerts(4, "Discharging", r.fired);
    assert.equal(r.fire, 5);
    r = P.checkAlerts(3, "Discharging", r.fired);
    assert.equal(r.fire, null);
});

test("histéresis: un salto de 25 a 4 % avisa solo del 5 % y marca los demás", () => {
    const r = P.checkAlerts(4, "Discharging", {});
    assert.equal(r.fire, 5);
    assert.deepEqual(Object.keys(r.fired).sort(), ["10", "20", "5"]);
});

test("histéresis: oscilar alrededor del 20 % no reenvía el aviso", () => {
    let fired = {};
    let r = P.checkAlerts(20, "Discharging", fired);
    assert.equal(r.fire, 20);
    fired = r.fired;
    for (const pct of [21, 20, 22, 23]) {
        r = P.checkAlerts(pct, "Discharging", fired);
        assert.equal(r.fire, null, "al " + pct + " % no debe avisar");
        fired = r.fired;
    }
    r = P.checkAlerts(24, "Discharging", fired); // 20 + HYST + 1: se re-arma
    assert.equal(r.fired[20], undefined);
    r = P.checkAlerts(19, "Discharging", r.fired);
    assert.equal(r.fire, 20, "tras subir por encima se vuelve a avisar");
});

test("cargando re-arma los avisos y no avisa", () => {
    const r1 = P.checkAlerts(4, "Discharging", {});
    const r2 = P.checkAlerts(4, "Charging", r1.fired);
    assert.equal(r2.fire, null);
    assert.deepEqual(r2.fired, {});
});

test("reglas de perfil: ahorro al bajar del umbral (una vez), rendimiento al enchufar", () => {
    let st = { last: null };
    let r = P.profileRule({ percent: 30, plugged: false, savePct: 20, perfOnPlug: true }, st);
    assert.equal(r.profile, null);
    r = P.profileRule({ percent: 19, plugged: false, savePct: 20, perfOnPlug: true }, r);
    assert.equal(r.profile, "power-saver");
    r = P.profileRule({ percent: 18, plugged: false, savePct: 20, perfOnPlug: true }, r);
    assert.equal(r.profile, null, "no repite el ahorro");
    r = P.profileRule({ percent: 18, plugged: true, savePct: 20, perfOnPlug: true }, r);
    assert.equal(r.profile, "performance");
    r = P.profileRule({ percent: 40, plugged: true, savePct: 20, perfOnPlug: true }, r);
    assert.equal(r.profile, null, "no repite el rendimiento");
});

test("reglas desactivadas: savePct 0 y perfOnPlug false no cambian nada", () => {
    let r = P.profileRule({ percent: 5, plugged: false, savePct: 0, perfOnPlug: false }, { last: null });
    assert.equal(r.profile, null);
    r = P.profileRule({ percent: 5, plugged: true, savePct: 0, perfOnPlug: false }, r);
    assert.equal(r.profile, null);
});

test("red desconocida (null) no aplica reglas", () => {
    const r = P.profileRule({ percent: 5, plugged: null, savePct: 20, perfOnPlug: true }, { last: null });
    assert.equal(r.profile, null);
});

test("plugged() mira las fuentes Mains", () => {
    assert.equal(P.plugged(P.parseSupplies(BAT)), false);
    assert.equal(P.plugged(P.parseSupplies("== BAT0 type=Battery\ncapacity=3\n")), null);
    assert.equal(P.plugged(P.parseSupplies("== ADP1 type=Mains\nonline=1\n")), true);
});

test("acción crítica: ejecuta una vez al llegar al umbral y se re-arma con histéresis", () => {
    let d = { done: false };
    let r = P.critical(6, "Discharging", 5, d.done);
    assert.equal(r.run, false);
    r = P.critical(5, "Discharging", 5, d.done);
    assert.equal(r.run, true);
    r = P.critical(4, "Discharging", 5, r.done);
    assert.equal(r.run, false, "no repite");
    r = P.critical(8, "Discharging", 5, r.done);   // dentro de la banda (5 + 3)
    assert.equal(r.run, false);
    assert.equal(r.done, true, "la banda mantiene el estado");
    r = P.critical(9, "Discharging", 5, r.done);   // por encima de la banda: se re-arma
    assert.equal(r.done, false);
    r = P.critical(4, "Discharging", 5, r.done);
    assert.equal(r.run, true, "vuelve a ejecutarse tras re-armar");
    r = P.critical(4, "Charging", 5, r.done);
    assert.equal(r.done, false, "al cargar se re-arma");
});

test("validación de umbral, perfil y ruta", () => {
    assert.equal(P.validThreshold(80), 80);
    assert.equal(P.validThreshold("60"), 60);
    assert.equal(P.validThreshold(39), null);
    assert.equal(P.validThreshold(101), null);
    assert.equal(P.validThreshold(80.5), null);
    assert.equal(P.validThreshold("80; rm -rf /"), null);
    assert.equal(P.validProfile("power-saver"), "power-saver");
    assert.equal(P.validProfile("x"), null);
    assert.equal(P.validProfile("__proto__"), null);
    assert.equal(P.thresholdPath("/sys/class/power_supply/BAT0/charge_control_end_threshold"), "/sys/class/power_supply/BAT0/charge_control_end_threshold");
    assert.equal(P.thresholdPath("/sys/class/power_supply/../../etc/passwd"), null);
    assert.equal(P.thresholdPath("/sys/class/power_supply/BAT0/x; rm"), null);
    assert.equal(P.thresholdPath("/sys/class/power_supply/BAT0/capacity"), null);
});

test("historial: recorta por ventana y por tamaño", () => {
    const now = 1000000;
    let h = [];
    h = P.appendHistory(h, { t: now - 2000000, pct: 10 }, now, 1000000, 100);
    assert.equal(h.length, 1, "la muestra vieja se descarta al añadir");
    for (let i = 0; i < 10; i++) h = P.appendHistory(h, { t: now - i, pct: i }, now, 1000000, 5);
    assert.equal(h.length, 5);
    assert.equal(h[h.length - 1].t, now - 9);
});

test("puntos del gráfico dentro del ancho", () => {
    const now = 100000;
    const pts = P.chartPoints([{ t: now, pct: 100 }, { t: now - 50000, pct: 0 }, { t: now - 200000, pct: 50 }], now, 100000, 200, 100);
    assert.equal(pts.length, 2);
    assert.equal(pts[0].x, 200);
    assert.equal(pts[0].y, 0);
    assert.equal(pts[1].x, 100);
    assert.equal(pts[1].y, 100);
});

test("SCRIPT de sysfs contra un árbol falso (pruebas de lectura)", () => {
    const root = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), "pwr-"));
    const mk = (name, files) => {
        fs.mkdirSync(path.join(root, name));
        for (const [k, v] of Object.entries(files)) fs.writeFileSync(path.join(root, name, k), v + "\n");
    };
    mk("BAT0", { type: "Battery", status: "Discharging", capacity: "44", energy_now: "20000000",
        energy_full: "45000000", energy_full_design: "50000000", power_now: "15000000", cycle_count: "321" });
    mk("ADP1", { type: "Mains", online: "0" });
    try {
        const out = execFileSync("sh", ["-c", P.SCRIPT, "sh", root], { encoding: "utf8" });
        const s = P.parseSupplies(out);
        const bat = s.find(x => x.name === "BAT0");
        assert.ok(bat, "lee BAT0");
        assert.equal(bat.fields.energy_full_design, "50000000");
        assert.equal(bat.fields.charge_control_end_threshold, undefined, "campo ausente no aparece");
        const b = P.battery(bat);
        assert.equal(b.healthPct, 90);
        assert.equal(P.plugged(s), false);
    } finally {
        fs.rmSync(root, { recursive: true, force: true });
    }
});
