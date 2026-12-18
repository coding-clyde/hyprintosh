// Pruebas de la lógica de recordatorios (shell/modules/calendar/remind.js). Ejecutar: node --test tests/
// Las fechas se construyen en hora local; conviene repetir con TZ=Europe/Madrid, TZ=UTC y TZ=America/New_York.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "..", "shell", "modules", "calendar", "remind.js"), "utf8").replace(".pragma library", "");
const R = new Function(src + `
return { parse, nextAfter, occurrences, normRepeat, dueNow, classify, fired, completed, snoozed, newId, sanitize, bucket, formatDue, describeRepeat, effectiveTime };
`)();

// Ahora de referencia: jueves 17 dic 2026, 10:30 (hora local).
const NOW = new Date(2026, 11, 17, 10, 30, 0, 0);
const at = (y, mo, d, h = 0, mi = 0) => new Date(y, mo, d, h, mi, 0, 0);
const same = (a, b) => assert.equal(a && a.getTime(), b && b.getTime(), `esperado ${b && b.toString()} y salió ${a && a.toString()}`);
const P = (text, now = NOW) => R.parse(text, now);

// ---------- análisis: casos del encargo ----------

test("mañana a las 9 llamar a Ana", () => {
    const r = P("mañana a las 9 llamar a Ana");
    assert.equal(r.title, "Llamar a Ana");
    same(r.due, at(2026, 11, 18, 9));
    assert.equal(r.repeat, null);
    assert.equal(r.ok, true);
});

test("cada lunes 8:30 gimnasio: repetición semanal y primera aparición", () => {
    const r = P("cada lunes 8:30 gimnasio");
    assert.equal(r.title, "Gimnasio");
    assert.deepEqual(r.repeat, { type: "weekly", interval: 1, days: [1] });
    same(r.due, at(2026, 11, 21, 8, 30));
});

test("en 2 horas sacar la pizza: desplazamiento exacto", () => {
    const r = P("en 2 horas sacar la pizza");
    assert.equal(r.title, "Sacar la pizza");
    same(r.due, at(2026, 11, 17, 12, 30));
});

test("en media hora y en hora y media", () => {
    same(P("en media hora té").due, at(2026, 11, 17, 11, 0));
    same(P("en hora y media té").due, at(2026, 11, 17, 12, 0));
});

test("dentro de 3 días conserva la hora actual", () => {
    same(P("dentro de 3 días revisar").due, at(2026, 11, 20, 10, 30));
});

test("pasado mañana a las 12 comer", () => {
    const r = P("pasado mañana a las 12 comer");
    same(r.due, at(2026, 11, 19, 12, 0));
    assert.equal(r.title, "Comer");
});

test("cambio de año: mañana desde el 31 dic a las 23:30", () => {
    const now = at(2026, 11, 31, 23, 30);
    same(P("mañana a las 9 brindar", now).due, at(2027, 0, 1, 9));
});

test("cambio de mes: mañana desde el 31 enero", () => {
    const now = at(2027, 0, 31, 10, 0);
    same(P("mañana comprar", now).due, at(2027, 1, 1, 9));
});

test("en 1 mes desde el 31 enero cae en 28 febrero (sin desbordar)", () => {
    const now = at(2027, 0, 31, 10, 0);
    same(P("en 1 mes renovar", now).due, at(2027, 1, 28, 10, 0));
});

test("año bisiesto: 29 de febrero 2028 existe, 2027 no", () => {
    const now = at(2027, 2, 1, 8, 0);
    const r = P("el 29 de febrero pagar", now);
    same(r.due, at(2028, 1, 29, 9));
});

test("29 de febrero de 2027 es fecha no válida: sin fecha y con aviso", () => {
    const r = P("29 de febrero de 2027 pagar");
    assert.equal(r.due, null);
    assert.ok(r.warnings.length > 0, "debe avisar de la fecha no válida");
});

test("29 de febrero anual salta a 28 en años no bisiestos", () => {
    const base = at(2028, 1, 29, 9);
    same(R.nextAfter(base, { type: "yearly", interval: 1 }, base), at(2029, 1, 28, 9));
});

test("hora ya pasada hoy: 'hoy a las 9' se mantiene y avisa", () => {
    const r = P("hoy a las 9 café");
    same(r.due, at(2026, 11, 17, 9));
    assert.ok(r.warnings.some(w => /pas/.test(w)));
});

test("solo hora ya pasada: pasa a mañana", () => {
    same(P("a las 9 llamar").due, at(2026, 11, 18, 9));
});

test("hora exactamente igual a la actual pasa a mañana", () => {
    same(P("a las 10:30 llamar").due, at(2026, 11, 18, 10, 30));
});

test("hora futura hoy", () => {
    same(P("a las 18 cena").due, at(2026, 11, 17, 18));
});

test("a las 10 de la noche y de la mañana", () => {
    same(P("a las 10 de la noche dormir").due, at(2026, 11, 17, 22));
    same(P("a las 8 de la mañana correr").due, at(2026, 11, 18, 8));
});

test("a las 12 del mediodía", () => {
    same(P("a las 12 del mediodía comer").due, at(2026, 11, 17, 12));
});

test("'a las 8 de la mañana' sin texto: título vacío y aviso", () => {
    const r = P("a las 8 de la mañana");
    assert.equal(r.ok, false);
    assert.ok(r.warnings.some(w => /Falta/.test(w)));
});

test("formato 18:00 y 7pm", () => {
    same(P("viernes 18:00 entregar informe").due, at(2026, 11, 18, 18));
    same(P("hoy 7pm cine").due, at(2026, 11, 17, 19));
});

test("prioridad: urgente, !! y prioridad media", () => {
    assert.equal(P("urgente llamar").priority, 2);
    assert.equal(P("pagar!!").priority, 2);
    assert.equal(P("comprar!").priority, 1);
    assert.equal(P("prioridad media revisar").priority, 1);
    assert.equal(P("llamar").priority, 0);
});

test("recurrencias: cada 2 días, cada 3 horas, todos los días", () => {
    const d = P("cada 2 días regar");
    assert.deepEqual(d.repeat, { type: "daily", interval: 2 });
    same(d.due, at(2026, 11, 19, 9));
    const h = P("cada 3 horas beber agua");
    assert.deepEqual(h.repeat, { type: "hourly", interval: 3 });
    same(h.due, at(2026, 11, 17, 13, 30));
    const t = P("todos los días a las 7 tomar pastilla");
    assert.deepEqual(t.repeat, { type: "daily", interval: 1 });
    same(t.due, at(2026, 11, 18, 7));
});

test("cada mes el 31: el día se fija y se recorta en meses cortos", () => {
    const r = P("cada mes el 31 pagar alquiler");
    assert.deepEqual(r.repeat, { type: "monthly", interval: 1, monthDay: 31 });
    same(r.due, at(2026, 11, 31, 9));
    const a = R.nextAfter(at(2026, 11, 31, 9), r.repeat, at(2026, 11, 31, 9));
    same(a, at(2027, 0, 31, 9));
    const b = R.nextAfter(at(2027, 0, 31, 9), r.repeat, at(2027, 0, 31, 9));
    same(b, at(2027, 1, 28, 9));
    const c = R.nextAfter(at(2027, 1, 28, 9), r.repeat, at(2027, 1, 28, 9));
    same(c, at(2027, 2, 31, 9));
});

test("cada año el 5 de mayo cumpleaños de mamá", () => {
    const r = P("cada año el 5 de mayo cumpleaños de mamá");
    assert.equal(r.title, "Cumpleaños de mamá");
    assert.deepEqual(r.repeat, { type: "yearly", interval: 1 });
    same(r.due, at(2027, 4, 5, 9));
});

test("días laborables y fines de semana", () => {
    const w = P("entre semana estudiar");
    assert.deepEqual(w.repeat, { type: "weekly", interval: 1, days: [1, 2, 3, 4, 5] });
    const f = P("cada fin de semana salir");
    assert.deepEqual(f.repeat, { type: "weekly", interval: 1, days: [6, 0] });
});

test("cada lunes y miércoles con tilde", () => {
    const r = P("cada lunes y miércoles a las 10 clase");
    assert.deepEqual(r.repeat.days, [1, 3]);
    same(r.due, at(2026, 11, 21, 10));
});

test("cada 2 semanas: intervalo semanal y día del ancla", () => {
    const r = P("cada 2 semanas el viernes a las 12 revisar");
    assert.equal(r.repeat.interval, 2);
    same(r.due, at(2026, 11, 18, 12));
    const next = R.nextAfter(r.due, r.repeat, r.due);
    same(next, at(2027, 0, 1, 12));
});

test("'el 15' sin mes: próximo día 15 con hora", () => {
    same(P("el 15 pagar").due, at(2027, 0, 15, 9));
});

test("fecha numérica 25/12 y 25/12/2027", () => {
    same(P("25/12 regalos").due, at(2026, 11, 25, 9));
    same(P("25/12/2027 regalos").due, at(2027, 11, 25, 9));
});

test("filler inicial y final se quitan del título", () => {
    assert.equal(P("recuérdame comprar pan mañana").title, "Comprar pan");
    assert.equal(P("apúntame llamar al médico mañana").title, "Llamar al médico");
});

test("entrada vacía no es válida", () => {
    assert.equal(P("").ok, false);
    assert.equal(P("   ").ok, false);
    assert.equal(P(undefined).ok, false);
});

test("'hoy' por la tarde y 'esta noche'", () => {
    same(P("hoy por la tarde leer").due, at(2026, 11, 17, 17));
    same(P("esta noche cenar").due, at(2026, 11, 17, 21));
});

test("el resumen legible incluye día, hora y repetición", () => {
    const r = P("cada lunes 8:30 gimnasio");
    assert.equal(r.summary, "lunes 08:30 · cada lunes");
});

// ---------- recurrencias: nextAfter / occurrences ----------

test("nextAfter diario estrictamente posterior", () => {
    const due = at(2026, 11, 1, 9);
    same(R.nextAfter(due, { type: "daily", interval: 1 }, at(2026, 11, 1, 9)), at(2026, 11, 2, 9));
    same(R.nextAfter(due, { type: "daily", interval: 1 }, at(2026, 11, 1, 8)), due);
    same(R.nextAfter(due, { type: "daily", interval: 3 }, at(2026, 11, 20, 0)), at(2026, 11, 22, 9));
});

test("nextAfter horario con intervalo", () => {
    const due = at(2026, 11, 1, 9);
    same(R.nextAfter(due, { type: "hourly", interval: 2 }, at(2026, 11, 1, 12, 0)), at(2026, 11, 1, 13));
});

test("nextAfter semanal con varios días respeta el orden y salta semanas", () => {
    const due = at(2026, 11, 14, 8, 30); // lunes 14 dic
    const rep = { type: "weekly", interval: 1, days: [1, 4] }; // lunes y jueves
    same(R.nextAfter(due, rep, due), at(2026, 11, 17, 8, 30));
    same(R.nextAfter(due, rep, at(2026, 11, 17, 8, 30)), at(2026, 11, 21, 8, 30));
});

test("nextAfter semanal de intervalo 2 salta una semana", () => {
    const due = at(2026, 11, 14, 8, 30);
    const rep = { type: "weekly", interval: 2, days: [1] };
    same(R.nextAfter(due, rep, due), at(2026, 11, 28, 8, 30));
});

test("nextAfter mensual sin día fijo usa el día del ancla", () => {
    const due = at(2026, 0, 15, 9);
    same(R.nextAfter(due, { type: "monthly", interval: 1 }, due), at(2026, 1, 15, 9));
});

test("nextAfter cuando la ancla está en el futuro devuelve el ancla", () => {
    const due = at(2027, 0, 1, 9);
    same(R.nextAfter(due, { type: "daily", interval: 1 }, NOW), due);
});

test("nextAfter con repetición inválida o sin fecha devuelve null", () => {
    assert.equal(R.nextAfter(at(2026, 0, 1), { type: "nope", interval: 1 }, NOW), null);
    assert.equal(R.nextAfter(new Date("x"), { type: "daily", interval: 1 }, NOW), null);
});

test("occurrences sin repetir: solo la fecha si cae en rango", () => {
    const r = { due: at(2026, 11, 20, 9).toISOString(), repeat: null };
    assert.equal(R.occurrences(r, at(2026, 11, 1), at(2026, 11, 31, 23, 59)).length, 1);
    assert.equal(R.occurrences(r, at(2026, 11, 21), at(2026, 11, 31)).length, 0);
});

test("occurrences semanal en una semana concreta", () => {
    const r = { due: at(2026, 11, 14, 8, 30).toISOString(), repeat: { type: "weekly", interval: 1, days: [1, 4] } };
    const occ = R.occurrences(r, at(2026, 11, 14), at(2026, 11, 20, 23, 59));
    assert.equal(occ.length, 2, "lunes 14 y jueves 17");
    same(occ[0], at(2026, 11, 14, 8, 30));
    same(occ[1], at(2026, 11, 17, 8, 30));
});

test("occurrences diaria cruzando cambio de mes y año", () => {
    const r = { due: at(2026, 11, 30, 9).toISOString(), repeat: { type: "daily", interval: 1 } };
    const occ = R.occurrences(r, at(2026, 11, 31), at(2027, 0, 2, 23));
    assert.equal(occ.length, 3);
    same(occ[1], at(2027, 0, 1, 9));
});

test("occurrences respeta el límite", () => {
    const r = { due: at(2026, 0, 1, 9).toISOString(), repeat: { type: "hourly", interval: 1 } };
    assert.equal(R.occurrences(r, at(2026, 0, 1), at(2026, 11, 31), 10).length, 10);
});

test("occurrences de una serie que empezó antes del rango", () => {
    const r = { due: at(2026, 0, 1, 9).toISOString(), repeat: { type: "monthly", interval: 1 } };
    const occ = R.occurrences(r, at(2026, 11, 1), at(2026, 11, 31));
    assert.equal(occ.length, 1);
    same(occ[0], at(2026, 11, 1, 9));
});

// ---------- normalización ----------

test("normRepeat acota intervalos y descarta tipos desconocidos", () => {
    assert.equal(R.normRepeat({ type: "daily", interval: 0 }).interval, 1);
    assert.equal(R.normRepeat({ type: "daily", interval: 5000 }).interval, 999);
    assert.equal(R.normRepeat({ type: "minutely", interval: 1 }), null);
    assert.equal(R.normRepeat(null), null);
    assert.deepEqual(R.normRepeat({ type: "weekly", interval: 1, days: [9, 3, 3, 1] }).days, [1, 3]);
});

test("sanitize descarta basura y completa campos", () => {
    const items = R.sanitize([
        null, 42, { title: "" }, { title: "   " },
        { title: " ok ", due: "no-es-fecha", priority: 9, list: "", repeat: { type: "bad" } },
        { title: "fija", id: "../../etc", due: new Date(2026, 0, 1, 9).toISOString(), done: "yes" }
    ]);
    assert.equal(items.length, 2);
    assert.equal(items[0].title, "ok");
    assert.equal(items[0].due, null);
    assert.equal(items[0].priority, 2);
    assert.equal(items[0].list, "Recordatorios");
    assert.equal(items[0].repeat, null);
    assert.match(items[1].id, /^[A-Za-z0-9_-]{1,40}$/);
    assert.equal(items[1].done, false);
    assert.equal(R.sanitize("no es lista").length, 0);
});

test("sanitize recorta textos largos", () => {
    const [r] = R.sanitize([{ title: "x".repeat(500), notes: "y".repeat(5000) }]);
    assert.equal(r.title.length, 300);
    assert.equal(r.notes.length, 2000);
});

// ---------- motor de avisos ----------

const base = (over) => Object.assign({ id: "a1", title: "T", notes: "", list: "Recordatorios", priority: 0,
    due: null, repeat: null, done: false, doneAt: null, snoozedUntil: null, firedKey: null }, over);
const apply = (r, patch) => Object.assign({}, r, patch);

test("dueNow incluye lo vencido y no lo ya avisado", () => {
    const r = base({ due: at(2026, 11, 17, 10).toISOString() });
    assert.equal(R.dueNow([r], NOW).length, 1);
    assert.equal(R.dueNow([base({ due: at(2026, 11, 17, 11).toISOString() })], NOW).length, 0);
    assert.equal(R.dueNow([apply(r, { firedKey: r.due })], NOW).length, 0);
    assert.equal(R.dueNow([base({ done: true, due: r.due })], NOW).length, 0);
    assert.equal(R.dueNow([base({ due: null })], NOW).length, 0);
});

test("dueNow ordena por hora efectiva", () => {
    const a = base({ id: "a", due: at(2026, 11, 17, 10, 20).toISOString() });
    const b = base({ id: "b", due: at(2026, 11, 17, 10, 5).toISOString() });
    assert.deepEqual(R.dueNow([a, b], NOW).map(x => x.id), ["b", "a"]);
});

test("una posposición reemplaza la hora de vencimiento", () => {
    const r = base({ due: at(2026, 11, 17, 10).toISOString() });
    const s = apply(r, R.snoozed(r, 15, NOW));
    assert.equal(R.dueNow([s], NOW).length, 0, "pospuesto a 10:45, no debe avisar a 10:30");
    const later = new Date(2026, 11, 17, 10, 46);
    assert.equal(R.dueNow([s], later).length, 1);
});

test("un aviso posterior a posponer no vuelve a sonar en bucle", () => {
    // Regresión: al avisar tras posponer, la hora original sigue en el pasado y no debe reavisar.
    const r = base({ due: at(2026, 11, 17, 10).toISOString() });
    const snz = apply(r, R.snoozed(r, 5, NOW));
    const t1 = new Date(2026, 11, 17, 10, 36);
    assert.equal(R.dueNow([snz], t1).length, 1, "hay que avisar cuando vence la posposición");
    const fired1 = apply(snz, R.fired(snz, t1));
    assert.equal(R.dueNow([fired1], new Date(2026, 11, 17, 10, 37)).length, 0, "no debe volver a sonar tras avisar");
    assert.equal(R.dueNow([fired1], new Date(2026, 11, 17, 12, 0)).length, 0, "tampoco más tarde");
});

test("un aviso normal de una vez no vuelve a sonar", () => {
    const r = base({ due: at(2026, 11, 17, 10).toISOString() });
    const t = new Date(2026, 11, 17, 10, 31);
    const f = apply(r, R.fired(r, t));
    assert.equal(R.dueNow([f], new Date(2026, 11, 17, 18)).length, 0);
});

test("una serie diaria avanza tras avisar, sin acumular avisos perdidos", () => {
    const r = base({ due: at(2026, 11, 10, 9).toISOString(), repeat: { type: "daily", interval: 1 } });
    const t = new Date(2026, 11, 17, 9, 0, 30);
    const f = apply(r, R.fired(r, t));
    same(new Date(f.due), at(2026, 11, 18, 9));
    assert.equal(R.dueNow([f], t).length, 0);
});

test("classify separa perdidos de los recién vencidos", () => {
    const old = base({ id: "old", due: at(2026, 11, 16, 9).toISOString() });
    const fresh = base({ id: "fresh", due: at(2026, 11, 17, 10, 29).toISOString() });
    const c = R.classify([old, fresh], NOW, 120000);
    assert.deepEqual(c.missed.map(x => x.id), ["old"]);
    assert.deepEqual(c.fresh.map(x => x.id), ["fresh"]);
});

test("completar una no repetitiva la marca hecha", () => {
    const r = base({ due: at(2026, 11, 17, 10).toISOString() });
    const c = R.completed(r, NOW);
    assert.equal(c.done, true);
    assert.ok(c.doneAt);
});

test("completar una repetitiva la deja en la siguiente aparición", () => {
    const r = base({ due: at(2026, 11, 14, 8, 30).toISOString(), repeat: { type: "weekly", interval: 1, days: [1] } });
    const c = R.completed(r, NOW);
    assert.equal(c.done, undefined);
    same(new Date(c.due), at(2026, 11, 21, 8, 30));
});

test("posponer limita minutos y deja un número válido", () => {
    const s = R.snoozed(base({}), 0, NOW);
    same(new Date(s.snoozedUntil), at(2026, 11, 17, 10, 31));
    const big = R.snoozed(base({}), 999999, NOW);
    assert.equal(new Date(big.snoozedUntil) - NOW, 7 * 24 * 60 * 60000);
    assert.equal(R.snoozed(base({}), "abc", NOW).snoozedUntil, new Date(NOW.getTime() + 15 * 60000).toISOString());
});

test("posponer 5, 15 y 60 minutos", () => {
    for (const m of [5, 15, 60]) {
        const s = R.snoozed(base({}), m, NOW);
        assert.equal(new Date(s.snoozedUntil) - NOW, m * 60000);
    }
});

test("effectiveTime prefiere la posposición", () => {
    const r = base({ due: at(2026, 11, 17, 10).toISOString(), snoozedUntil: at(2026, 11, 17, 11).toISOString() });
    same(R.effectiveTime(r), at(2026, 11, 17, 11));
});

test("newId produce identificadores válidos y distintos", () => {
    const a = R.newId(NOW, 0.1), b = R.newId(NOW, 0.2);
    assert.match(a, /^[A-Za-z0-9_-]{1,40}$/);
    assert.notEqual(a, b);
});

// ---------- vistas y texto ----------

test("bucket clasifica vencido, hoy, próximo, sin fecha y hecho", () => {
    assert.equal(R.bucket(base({ due: at(2026, 11, 17, 8).toISOString() }), NOW), "overdue");
    assert.equal(R.bucket(base({ due: at(2026, 11, 17, 18).toISOString() }), NOW), "today");
    assert.equal(R.bucket(base({ due: at(2026, 11, 18, 8).toISOString() }), NOW), "upcoming");
    assert.equal(R.bucket(base({ due: at(2026, 11, 16, 8).toISOString() }), NOW), "overdue");
    assert.equal(R.bucket(base({}), NOW), "nodate");
    assert.equal(R.bucket(base({ done: true }), NOW), "done");
});

test("formatDue usa hoy, mañana, ayer y días de la semana", () => {
    assert.equal(R.formatDue(at(2026, 11, 17, 18), NOW), "hoy 18:00");
    assert.equal(R.formatDue(at(2026, 11, 18, 9), NOW), "mañana 09:00");
    assert.equal(R.formatDue(at(2026, 11, 16, 9), NOW), "ayer 09:00");
    assert.equal(R.formatDue(at(2026, 11, 20, 9), NOW), "domingo 09:00");
    assert.equal(R.formatDue(at(2027, 0, 5, 9), NOW), "mar 5 ene 2027 09:00");
    assert.equal(R.formatDue(null, NOW), "Sin fecha");
});

test("describeRepeat es legible", () => {
    assert.equal(R.describeRepeat({ type: "weekly", interval: 1, days: [1, 2, 3, 4, 5] }), "de lunes a viernes");
    assert.equal(R.describeRepeat({ type: "weekly", interval: 1, days: [6, 0] }), "fines de semana");
    assert.equal(R.describeRepeat({ type: "daily", interval: 4 }), "cada 4 días");
    assert.equal(R.describeRepeat({ type: "yearly", interval: 1 }), "cada año");
    assert.equal(R.describeRepeat(null), "");
});

// ---------- robustez ----------

test("parse no falla con textos raros ni números enormes", () => {
    for (const s of ["a las 99 nada", "cada 0 días x", "en 99999999999999 horas x", "el 45 de enero x", "!!!!!!!!", "\u0000\u0001 hola", "de de de la el"]) {
        const r = P(s);
        assert.ok(r && typeof r.title === "string");
        assert.ok(r.due === null || r.due instanceof Date);
    }
});

test("parse acepta texto ya normalizado en NFD (tildes separadas)", () => {
    const nfd = "mañana a las 9 reunión".normalize("NFD");
    same(P(nfd).due, at(2026, 11, 18, 9));
});

test("una serie diaria a las 9 sigue a las 9 locales al cruzar el cambio de hora", () => {
    // 29 mar 2026: en Europa/Madrid el reloj salta de 02:00 a 03:00. Con TZ distinta la prueba sigue siendo válida.
    const due = at(2026, 2, 27, 9);
    const occ = R.occurrences({ due: due.toISOString(), repeat: { type: "daily", interval: 1 } }, at(2026, 2, 28), at(2026, 3, 1, 23));
    assert.equal(occ.length, 5, "del 28 de marzo al 1 de abril");
    for (const o of occ) assert.equal(o.getHours(), 9);
});
