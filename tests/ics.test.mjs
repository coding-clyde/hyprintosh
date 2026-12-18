// Pruebas del parser ICS (shell/modules/calendar/ics.js). Ejecutar: node --test tests/
// Repetir con TZ=Europe/Madrid, TZ=UTC y TZ=America/New_York.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "..", "shell", "modules", "calendar", "ics.js"), "utf8").replace(".pragma library", "");
const I = new Function(src + `
return { parseIcs, occurrencesIn, agenda, daysWithEvents, buildCalendar, buildVEvent, parseRRule, parseDateValue, parseDuration, unfold, unescapeText, escapeText, foldLine };
`)();

const at = (y, mo, d, h = 0, mi = 0) => new Date(y, mo, d, h, mi, 0, 0);
const iso = (t) => t.getTime();
const cal = (...vevents) => "BEGIN:VCALENDAR\r\nVERSION:2.0\r\n" + vevents.map(v => "BEGIN:VEVENT\r\n" + v + "\r\nEND:VEVENT\r\n").join("") + "END:VCALENDAR\r\n";
const WIN_FROM = at(2026, 0, 1), WIN_TO = at(2027, 11, 31, 23, 59);

test("evento puntual con DTSTART/DTEND en hora local", () => {
    const r = I.parseIcs(cal("UID:a\nDTSTART:20261225T100000\nDTEND:20261225T113000\nSUMMARY:Comida"));
    assert.equal(r.events.length, 1);
    const e = r.events[0];
    assert.equal(e.summary, "Comida");
    assert.equal(iso(e.start), iso(at(2026, 11, 25, 10)));
    assert.equal(iso(e.end), iso(at(2026, 11, 25, 11, 30)));
    assert.equal(e.allDay, false);
});

test("UTC (Z) se interpreta como instante UTC", () => {
    const r = I.parseIcs(cal("UID:u\nDTSTART:20261225T100000Z\nDTEND:20261225T110000Z\nSUMMARY:X"));
    assert.equal(r.events[0].start.toISOString(), "2026-12-25T10:00:00.000Z");
    assert.equal(r.events[0].end.toISOString(), "2026-12-25T11:00:00.000Z");
});

test("todo el día: DTEND es exclusivo y sin DTEND dura un día", () => {
    const r = I.parseIcs(cal("UID:d\nDTSTART;VALUE=DATE:20261224\nDTEND;VALUE=DATE:20261226\nSUMMARY:Vacaciones",
        "UID:d2\nDTSTART;VALUE=DATE:20261230\nSUMMARY:Un día"));
    const [a, b] = r.events;
    assert.equal(a.allDay, true);
    assert.equal(iso(a.end), iso(at(2026, 11, 26)));
    assert.equal(iso(b.end), iso(at(2026, 11, 31)));
    const occ = I.agenda(r.events, at(2026, 11, 24), at(2026, 11, 25, 23));
    assert.equal(occ.length, 1);
});

test("DURATION sustituye a DTEND", () => {
    const r = I.parseIcs(cal("UID:x\nDTSTART:20261225T100000\nDURATION:PT1H30M\nSUMMARY:D"));
    assert.equal(iso(r.events[0].end), iso(at(2026, 11, 25, 11, 30)));
});

test("líneas plegadas y escapes de texto", () => {
    const r = I.parseIcs(cal("UID:f\nDTSTART:20261225T100000\nSUMMARY:Reunión con Ana\\, Luis\\; y\n  equipo\nLOCATION:Sala 1\\nPlanta 2\nDESCRIPTION:línea1\\nlínea2"));
    const e = r.events[0];
    assert.equal(e.summary, "Reunión con Ana, Luis; y equipo");
    assert.equal(e.location, "Sala 1\nPlanta 2");
    assert.equal(e.description, "línea1\nlínea2");
});

test("CRLF y espacio de plegado: el espacio tras el pliegue se quita", () => {
    assert.deepEqual(I.unfold("A:1\r\n 2\r\nB:3"), ["A:12", "B:3"]);
});

test("los dos puntos dentro de parámetros entre comillas no rompen la línea", () => {
    const r = I.parseIcs(cal('UID:q\nDTSTART;TZID="Europe:Madrid":20261225T100000\nSUMMARY:Q'));
    assert.equal(r.events.length, 1);
    assert.equal(iso(r.events[0].start), iso(at(2026, 11, 25, 10)));
});

test("sin DTSTART válido se omite con aviso", () => {
    const r = I.parseIcs(cal("UID:bad\nDTSTART:20261340T990000\nSUMMARY:mal", "UID:ok\nDTSTART:20261225T100000\nSUMMARY:bien"));
    assert.equal(r.events.length, 1);
    assert.equal(r.events[0].summary, "bien");
    assert.ok(r.warnings.some(w => /DTSTART/.test(w)));
});

test("texto que no es ICS genera aviso y ningún evento", () => {
    const r = I.parseIcs("hola mundo");
    assert.equal(r.events.length, 0);
    assert.ok(r.warnings.length > 0);
});

test("semanal con BYDAY y COUNT", () => {
    const r = I.parseIcs(cal("UID:w\nDTSTART:20261214T083000\nRRULE:FREQ=WEEKLY;BYDAY=MO,TH;COUNT=4\nSUMMARY:Clase"));
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    assert.equal(occ.length, 4);
    assert.equal(iso(occ[0].start), iso(at(2026, 11, 14, 8, 30)));
    assert.equal(iso(occ[1].start), iso(at(2026, 11, 17, 8, 30)));
    assert.equal(iso(occ[3].start), iso(at(2026, 11, 24, 8, 30)));
    assert.ok(occ.every(o => o.recurring));
});

test("semanal con UNTIL corta en la fecha indicada", () => {
    const r = I.parseIcs(cal("UID:u2\nDTSTART:20261214T090000\nRRULE:FREQ=WEEKLY;UNTIL=20261230T000000Z\nSUMMARY:U"));
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    assert.equal(occ.length, 3);
});

test("intervalo 2 semanas", () => {
    const r = I.parseIcs(cal("UID:i\nDTSTART:20261214T090000\nRRULE:FREQ=WEEKLY;INTERVAL=2;COUNT=3\nSUMMARY:I"));
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    assert.deepEqual(occ.map(o => [o.start.getMonth(), o.start.getDate()]), [[11, 14], [11, 28], [0, 11]]);
});

test("diaria cruzando fin de mes y año", () => {
    const r = I.parseIcs(cal("UID:dd\nDTSTART:20261230T090000\nRRULE:FREQ=DAILY;COUNT=4\nSUMMARY:D"));
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    assert.equal(occ.length, 4);
    assert.equal(iso(occ[3].start), iso(at(2027, 0, 2, 9)));
});

test("EXDATE quita una aparición concreta", () => {
    const r = I.parseIcs(cal("UID:ex\nDTSTART:20261214T090000\nRRULE:FREQ=DAILY;COUNT=3\nEXDATE:20261215T090000\nSUMMARY:E"));
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    assert.deepEqual(occ.map(o => o.start.getDate()), [14, 16]);
});

test("EXDATE de todo el día coincide por fecha", () => {
    const r = I.parseIcs(cal("UID:exd\nDTSTART;VALUE=DATE:20261214\nRRULE:FREQ=DAILY;COUNT=3\nEXDATE;VALUE=DATE:20261215\nSUMMARY:E"));
    assert.deepEqual(I.agenda(r.events, WIN_FROM, WIN_TO).map(o => o.start.getDate()), [14, 16]);
});

test("mensual sin día explícito: el 31 se salta en meses cortos", () => {
    const r = I.parseIcs(cal("UID:m\nDTSTART:20261031T090000\nRRULE:FREQ=MONTHLY;COUNT=4\nSUMMARY:M"));
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    assert.deepEqual(occ.map(o => o.start.getMonth()), [9, 11, 0, 2]);
});

test("mensual con BYMONTHDAY", () => {
    const r = I.parseIcs(cal("UID:m2\nDTSTART:20261001T090000\nRRULE:FREQ=MONTHLY;BYMONTHDAY=1,15;COUNT=4\nSUMMARY:M"));
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    assert.deepEqual(occ.map(o => o.start.getDate()), [1, 15, 1, 15]);
});

test("mensual con ordinal: primer lunes y último viernes", () => {
    const first = I.parseIcs(cal("UID:p\nDTSTART:20261201T100000\nRRULE:FREQ=MONTHLY;BYDAY=1MO;COUNT=2\nSUMMARY:P"));
    const occ = I.agenda(first.events, WIN_FROM, WIN_TO);
    assert.deepEqual(occ.map(o => o.start.getDate()), [7, 4]);   // 7 dic 2026 y 4 ene 2027 son lunes
    const last = I.parseIcs(cal("UID:l\nDTSTART:20261201T100000\nRRULE:FREQ=MONTHLY;BYDAY=-1FR;COUNT=2\nSUMMARY:L"));
    assert.deepEqual(I.agenda(last.events, WIN_FROM, WIN_TO).map(o => o.start.getDate()), [25, 29]);
});

test("anual el 29 de febrero: solo años bisiestos", () => {
    const r = I.parseIcs(cal("UID:y\nDTSTART;VALUE=DATE:20280229\nRRULE:FREQ=YEARLY;COUNT=2\nSUMMARY:Bisiesto"));
    const occ = I.agenda(r.events, at(2026, 0, 1), at(2032, 11, 31));
    assert.equal(occ.length, 2);
    assert.equal(iso(occ[0].start), iso(at(2028, 1, 29)));
    assert.equal(iso(occ[1].start), iso(at(2032, 1, 29)));
});

test("anual con BYMONTH y BYDAY ordinal", () => {
    const r = I.parseIcs(cal("UID:ya\nDTSTART:20260101T100000\nRRULE:FREQ=YEARLY;BYMONTH=11;BYDAY=4TH;COUNT=2\nSUMMARY:Gracias"));
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    // Cuarto jueves de noviembre: 26 nov 2026 y 25 nov 2027.
    assert.deepEqual(occ.map(o => [o.start.getFullYear(), o.start.getMonth(), o.start.getDate()]), [[2026, 10, 26], [2027, 10, 25]]);
});

test("regla no soportada se avisa y se sigue", () => {
    const r = I.parseIcs(cal("UID:bs\nDTSTART:20261201T100000\nRRULE:FREQ=MONTHLY;BYDAY=MO,TU;BYSETPOS=1\nSUMMARY:S"));
    assert.ok(r.warnings.some(w => /BYSETPOS/.test(w)));
    assert.ok(r.events[0].rule);
});

test("FREQ desconocida: sin regla y con aviso", () => {
    const r = I.parseIcs(cal("UID:hz\nDTSTART:20261201T100000\nRRULE:FREQ=HOURLY\nSUMMARY:H"));
    assert.equal(r.events[0].rule, null);
    assert.ok(r.warnings.length > 0);
});

test("RECURRENCE-ID modifica una aparición y CANCELLED la quita", () => {
    const text = cal(
        "UID:s\nDTSTART:20261214T090000\nRRULE:FREQ=DAILY;COUNT=3\nSUMMARY:Serie",
        "UID:s\nRECURRENCE-ID:20261215T090000\nDTSTART:20261215T150000\nSUMMARY:Movida",
        "UID:s\nRECURRENCE-ID:20261216T090000\nSTATUS:CANCELLED\nDTSTART:20261216T090000\nSUMMARY:Serie"
    );
    const r = I.parseIcs(text);
    assert.equal(r.events.length, 1, "las modificaciones se enlazan a su serie");
    const occ = I.agenda(r.events, WIN_FROM, WIN_TO);
    assert.deepEqual(occ.map(o => [o.start.getDate(), o.start.getHours(), o.summary]), [[14, 9, "Serie"], [15, 15, "Movida"]]);
});

test("evento cancelado suelto no aparece", () => {
    const r = I.parseIcs(cal("UID:c\nDTSTART:20261225T100000\nSTATUS:CANCELLED\nSUMMARY:X"));
    assert.equal(I.agenda(r.events, WIN_FROM, WIN_TO).length, 0);
});

test("solapamiento: un evento que empieza antes del rango y termina dentro cuenta", () => {
    const r = I.parseIcs(cal("UID:o\nDTSTART:20261231T230000\nDTEND:20270101T010000\nSUMMARY:Noche"));
    const occ = I.agenda(r.events, at(2027, 0, 1), at(2027, 0, 1, 23));
    assert.equal(occ.length, 1);
});

test("agenda ordenada por inicio y límite respetado", () => {
    const r = I.parseIcs(cal(
        "UID:1\nDTSTART:20261225T120000\nSUMMARY:B",
        "UID:2\nDTSTART:20261225T080000\nSUMMARY:A",
        "UID:3\nDTSTART:20261225T080000\nSUMMARY:C",
        "UID:4\nDTSTART:20261225T090000\nSUMMARY:D",
        "UID:5\nDTSTART:20261225T070000\nSUMMARY:E",
        "UID:6\nDTSTART:20261225T150000\nSUMMARY:F"
    ));
    const occ = I.agenda(r.events, at(2026, 11, 25), at(2026, 11, 26), 5);
    assert.equal(occ.length, 5);
    assert.equal(occ[0].summary, "E");
    for (let i = 1; i < occ.length; i++) assert.ok(occ[i - 1].start <= occ[i].start);
});

test("daysWithEvents marca los días ocupados, incluido un evento de varios días", () => {
    const r = I.parseIcs(cal(
        "UID:a\nDTSTART;VALUE=DATE:20261220\nDTEND;VALUE=DATE:20261223\nSUMMARY:Feria",
        "UID:b\nDTSTART:20261225T100000\nSUMMARY:Navidad"
    ));
    const keys = I.daysWithEvents(r.events, at(2026, 11, 1), at(2026, 11, 31, 23));
    assert.deepEqual(Object.keys(keys).sort(), ["2026-12-20", "2026-12-21", "2026-12-22", "2026-12-25"]);
});

test("parseDuration y parseDateValue", () => {
    assert.equal(I.parseDuration("PT1H"), 3600000);
    assert.equal(I.parseDuration("P1W"), 7 * 86400000);
    assert.equal(I.parseDuration("nope"), null);
    assert.equal(I.parseDateValue("20260230T100000", ""), null);
    assert.equal(I.parseDateValue("basura", ""), null);
});

test("parseRRule rechaza FREQ inválida y normaliza INTERVAL", () => {
    assert.equal(I.parseRRule("FREQ=SECONDLY"), null);
    assert.equal(I.parseRRule("FREQ=DAILY;INTERVAL=0").interval, 1);
    assert.equal(I.parseRRule("FREQ=DAILY;COUNT=abc").count, null);
});

test("ida y vuelta: lo que se escribe se vuelve a leer igual", () => {
    const ev = {
        uid: "hyp-1", summary: "Reunión, urgente; sí\\no", location: "Sala 3", description: "línea1\nlínea2",
        start: at(2026, 11, 25, 10, 15), end: at(2026, 11, 25, 11, 45), allDay: false
    };
    const text = I.buildCalendar([ev], at(2026, 11, 18));
    assert.match(text, /^BEGIN:VCALENDAR\r\n/);
    assert.match(text, /DTSTART:\d{8}T\d{6}Z/);
    const back = I.parseIcs(text);
    assert.deepEqual(back.warnings, []);
    const e = back.events[0];
    assert.equal(e.summary, ev.summary);
    assert.equal(e.location, ev.location);
    assert.equal(e.description, ev.description);
    assert.equal(iso(e.start), iso(ev.start));
    assert.equal(iso(e.end), iso(ev.end));
});

test("ida y vuelta de todo el día", () => {
    const ev = { uid: "hyp-2", summary: "Cumple", start: at(2026, 4, 5), end: at(2026, 4, 6), allDay: true };
    const back = I.parseIcs(I.buildCalendar([ev]));
    const e = back.events[0];
    assert.equal(e.allDay, true);
    assert.equal(iso(e.start), iso(at(2026, 4, 5)));
    assert.equal(iso(e.end), iso(at(2026, 4, 6)));
});

test("líneas escritas no superan 75 octetos y el texto acentuado se pliega sin romper caracteres", () => {
    const longTitle = "ñ".repeat(80) + " 😀 fin";
    const ev = { uid: "hyp-3", summary: longTitle, start: at(2026, 11, 25, 10), end: at(2026, 11, 25, 11), allDay: false };
    const text = I.buildCalendar([ev]);
    for (const line of text.split("\r\n")) assert.ok(Buffer.byteLength(line, "utf8") <= 75, "línea demasiado larga: " + line);
    const back = I.parseIcs(text);
    assert.equal(back.events[0].summary, longTitle);
});

test("calendario vacío sigue siendo ICS válido", () => {
    const text = I.buildCalendar([]);
    assert.ok(text.startsWith("BEGIN:VCALENDAR") && text.trimEnd().endsWith("END:VCALENDAR"));
    assert.equal(I.parseIcs(text).events.length, 0);
});

test("texto de un VEVENT sin UID recibe identificador", () => {
    const r = I.parseIcs(cal("DTSTART:20261225T100000\nSUMMARY:sin uid"));
    assert.ok(r.events[0].uid.length > 0);
});
