.pragma library

// Lectura y escritura de calendarios iCalendar (RFC 5545), lógica pura.
// Soportado: líneas plegadas, escapes de texto, DTSTART/DTEND/DURATION, todo el día,
// UTC (Z), hora local/flotante y TZID (se interpreta como hora local: sin base de zonas horarias),
// RRULE con FREQ=DAILY|WEEKLY|MONTHLY|YEARLY, INTERVAL, BYDAY (con ordinal en mensual/anual),
// BYMONTHDAY, BYMONTH, COUNT, UNTIL; EXDATE; eventos modificados (RECURRENCE-ID) sobre una serie.
// No soportado (se avisa): BYSETPOS, BYWEEKNO, BYYEARDAY, BYHOUR/BYMINUTE, zonas horarias con reglas propias.

var FREQS = ["DAILY", "WEEKLY", "MONTHLY", "YEARLY"];
var WD = { SU: 0, MO: 1, TU: 2, WE: 3, TH: 4, FR: 5, SA: 6 };
var DAY_MS = 86400000;
var MAX_PERIODS = 20000;

// ---------- fechas ----------

// Construye una fecha en UTC o en hora local según el evento. Admite desbordes (día 32, mes 13).
function mk(y, mo, d, h, mi, s, utc) {
    return utc ? new Date(Date.UTC(y, mo, d, h, mi, s)) : new Date(y, mo, d, h, mi, s);
}
function fields(t, utc) {
    return utc
        ? { y: t.getUTCFullYear(), mo: t.getUTCMonth(), d: t.getUTCDate(), h: t.getUTCHours(), mi: t.getUTCMinutes(), s: t.getUTCSeconds(), wd: t.getUTCDay() }
        : { y: t.getFullYear(), mo: t.getMonth(), d: t.getDate(), h: t.getHours(), mi: t.getMinutes(), s: t.getSeconds(), wd: t.getDay() };
}
function daysIn(y, mo) { return new Date(Date.UTC(y, mo + 1, 0)).getUTCDate(); }
function pad(n, w) { let s = String(Math.abs(n)); while (s.length < (w || 2)) s = "0" + s; return (n < 0 ? "-" : "") + s; }

// Valor de una fecha ICS. Devuelve { date, allDay, utc } o null si no es válida.
function parseDateValue(value, params) {
    const v = String(value || "").trim();
    let m = /^(\d{4})(\d{2})(\d{2})$/.exec(v);
    if (m || (params && /VALUE=DATE(?!-TIME)/i.test(params))) {
        const mm = m || /^(\d{4})(\d{2})(\d{2})/.exec(v);
        if (!mm) return null;
        const y = +mm[1], mo = +mm[2] - 1, d = +mm[3];
        if (mo < 0 || mo > 11 || d < 1 || d > daysIn(y, mo)) return null;
        return { date: mk(y, mo, d, 0, 0, 0, false), allDay: true, utc: false };
    }
    m = /^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})(Z?)$/.exec(v);
    if (!m) return null;
    const y = +m[1], mo = +m[2] - 1, d = +m[3], h = +m[4], mi = +m[5], s = +m[6];
    if (mo < 0 || mo > 11 || d < 1 || d > daysIn(y, mo) || h > 23 || mi > 59 || s > 60) return null;
    const utc = m[7] === "Z";
    return { date: mk(y, mo, d, h, mi, Math.min(s, 59), utc), allDay: false, utc: utc };
}

// Texto ICS: desescapa \n \, \; \\.
function unescapeText(s) {
    // Una sola pasada: así "\\n" (barra escapada seguida de n) no se confunde con un salto de línea.
    return String(s || "").replace(/\\([\\,;nN])/g, (m, c) => (c === "n" || c === "N" ? "\n" : c));
}
function escapeText(s) {
    return String(s === undefined || s === null ? "" : s).replace(/\\/g, "\\\\").replace(/;/g, "\\;").replace(/,/g, "\\,").replace(/\r?\n/g, "\\n");
}

// Duración ISO 8601 de iCalendar (PnW, PnDTnHnMnS). Devuelve ms o null.
function parseDuration(v) {
    const m = /^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$/.exec(String(v || "").trim());
    if (!m || v.indexOf("P") < 0) return null;
    const ms = ((+m[2] || 0) * 7 + (+m[3] || 0)) * DAY_MS + (+m[4] || 0) * 3600000 + (+m[5] || 0) * 60000 + (+m[6] || 0) * 1000;
    return m[1] === "-" ? -ms : ms;
}

// ---------- desdoblado de líneas ----------

function unfold(text) {
    const lines = String(text || "").replace(/\r\n?/g, "\n").split("\n");
    const out = [];
    for (const l of lines) {
        if ((l.charAt(0) === " " || l.charAt(0) === "\t") && out.length) out[out.length - 1] += l.slice(1);
        else if (l.length) out.push(l);
    }
    return out;
}

// "NOMBRE;PARAM=X:valor" -> { name, params, value }. Los dos puntos dentro de comillas no cuentan.
function splitLine(line) {
    let inQ = false, idx = -1;
    for (let i = 0; i < line.length; i++) {
        const c = line.charAt(i);
        if (c === '"') inQ = !inQ;
        else if (c === ":" && !inQ) { idx = i; break; }
    }
    if (idx < 0) return null;
    const head = line.slice(0, idx);
    const semi = head.indexOf(";");
    return {
        name: (semi < 0 ? head : head.slice(0, semi)).toUpperCase(),
        params: semi < 0 ? "" : head.slice(semi + 1),
        value: line.slice(idx + 1)
    };
}

// ---------- RRULE ----------

function parseRRule(v) {
    const parts = {};
    for (const kv of String(v || "").split(";")) {
        const i = kv.indexOf("=");
        if (i > 0) parts[kv.slice(0, i).toUpperCase()] = kv.slice(i + 1);
    }
    const freq = (parts.FREQ || "").toUpperCase();
    if (FREQS.indexOf(freq) < 0) return null;
    const rule = { freq: freq, interval: 1, count: null, until: null, untilUtc: false, byDay: null, byMonthDay: null, byMonth: null, unsupported: [] };
    const iv = parseInt(parts.INTERVAL);
    rule.interval = isNaN(iv) || iv < 1 ? 1 : Math.min(iv, 9999);
    if (parts.COUNT !== undefined) { const c = parseInt(parts.COUNT); rule.count = isNaN(c) || c < 1 ? null : c; }
    if (parts.UNTIL) {
        const u = parseDateValue(parts.UNTIL, "");
        if (u) { rule.until = u.date; rule.untilUtc = u.utc; }
    }
    if (parts.BYDAY) {
        rule.byDay = [];
        for (const tok of parts.BYDAY.split(",")) {
            const m = /^([+-]?\d{1,2})?(SU|MO|TU|WE|TH|FR|SA)$/i.exec(tok.trim());
            if (m) rule.byDay.push({ wd: WD[m[2].toUpperCase()], nth: m[1] ? parseInt(m[1]) : 0 });
        }
        if (!rule.byDay.length) rule.byDay = null;
    }
    if (parts.BYMONTHDAY) {
        rule.byMonthDay = parts.BYMONTHDAY.split(",").map(Number).filter(n => n >= 1 && n <= 31 || (n <= -1 && n >= -31));
        if (!rule.byMonthDay.length) rule.byMonthDay = null;
    }
    if (parts.BYMONTH) {
        rule.byMonth = parts.BYMONTH.split(",").map(n => parseInt(n) - 1).filter(n => n >= 0 && n <= 11);
        if (!rule.byMonth.length) rule.byMonth = null;
    }
    for (const k of ["BYSETPOS", "BYWEEKNO", "BYYEARDAY", "BYHOUR", "BYMINUTE", "BYSECOND"]) if (parts[k] !== undefined) rule.unsupported.push(k);
    return rule;
}

// Días del mes (1..n) que cumplen la regla mensual/anual.
function monthDays(rule, y, mo, dtstart) {
    const n = daysIn(y, mo);
    let days = [];
    if (rule.byDay) {
        const set = {};
        for (const b of rule.byDay) {
            const matches = [];
            for (let d = 1; d <= n; d++) if (new Date(Date.UTC(y, mo, d)).getUTCDay() === b.wd) matches.push(d);
            if (!b.nth) matches.forEach(d => set[d] = true);
            else {
                const pick = b.nth > 0 ? matches[b.nth - 1] : matches[matches.length + b.nth];
                if (pick) set[pick] = true;
            }
        }
        days = Object.keys(set).map(Number);
    } else if (rule.byMonthDay) {
        const set = {};
        for (const x of rule.byMonthDay) {
            const d = x > 0 ? x : n + 1 + x;
            if (d >= 1 && d <= n) set[d] = true;
        }
        days = Object.keys(set).map(Number);
    } else {
        // Sin día explícito: el día del inicio (si no existe ese mes, se salta, como manda RFC 5545).
        if (dtstart.d <= n) days = [dtstart.d];
    }
    return days.sort((a, b) => a - b);
}

// Todas las fechas de inicio de una serie, en orden, hasta `to` (o COUNT/UNTIL). Devuelve Date[].
function expandStarts(ev, rule, to, extraLimit) {
    const utc = ev.utc, st = fields(ev.start, utc);
    const out = [];
    const cap = extraLimit || 5000;
    let total = 0;
    const emit = (t) => {
        if (rule.until && (rule.untilUtc ? t > rule.until : t > (ev.allDay ? rule.until : rule.until))) return false;
        if (rule.count !== null && total >= rule.count) return false;
        total++;
        if (t.getTime() >= ev.start.getTime()) out.push(t);
        return out.length < cap;
    };
    const wdSet = rule.byDay ? rule.byDay.map(b => b.wd) : null;
    for (let k = 0; k < MAX_PERIODS; k++) {
        let periodStart;
        const cands = [];
        if (rule.freq === "DAILY") {
            const t = mk(st.y, st.mo, st.d + k * rule.interval, st.h, st.mi, st.s, utc);
            periodStart = t;
            cands.push(t);
        } else if (rule.freq === "WEEKLY") {
            const monday = st.d - ((st.wd + 6) % 7) + k * rule.interval * 7;
            periodStart = mk(st.y, st.mo, monday, 0, 0, 0, utc);
            const days = wdSet || [st.wd];
            for (const w of days) cands.push(mk(st.y, st.mo, monday + ((w + 6) % 7), st.h, st.mi, st.s, utc));
            cands.sort((a, b) => a - b);
        } else if (rule.freq === "MONTHLY") {
            const mi0 = st.y * 12 + st.mo + k * rule.interval;
            const y = Math.floor(mi0 / 12), mo = mi0 % 12;
            periodStart = mk(y, mo, 1, 0, 0, 0, utc);
            for (const d of monthDays(rule, y, mo, st)) cands.push(mk(y, mo, d, st.h, st.mi, st.s, utc));
        } else {
            const y = st.y + k * rule.interval;
            periodStart = mk(y, 0, 1, 0, 0, 0, utc);
            const months = rule.byMonth || [st.mo];
            for (const mo of months) for (const d of monthDays(rule, y, mo, st)) cands.push(mk(y, mo, d, st.h, st.mi, st.s, utc));
            cands.sort((a, b) => a - b);
        }
        if (periodStart.getTime() > to.getTime() && rule.count === null) break;
        for (const t of cands) if (!emit(t)) return out;
        if (rule.count !== null && total >= rule.count) break;
    }
    return out;
}

// ---------- parseo de calendario ----------

// Devuelve { events: [...], warnings: [...] }. Cada evento:
// { uid, summary, location, description, start, end, allDay, utc, rule, exdates: Set<number>, overrides: [] }
function parseIcs(text) {
    const lines = unfold(text);
    const warnings = [];
    const events = [];
    const overrides = [];
    let cur = null;
    let sawCal = false;
    for (const line of lines) {
        const p = splitLine(line);
        if (!p) continue;
        if (p.name === "BEGIN" && p.value.toUpperCase() === "VCALENDAR") { sawCal = true; continue; }
        if (p.name === "BEGIN" && p.value.toUpperCase() === "VEVENT") { cur = { exdateRaw: [], props: {} }; continue; }
        if (p.name === "END" && p.value.toUpperCase() === "VEVENT") {
            if (cur) finishEvent(cur, events, overrides, warnings);
            cur = null;
            continue;
        }
        if (!cur) continue;
        if (p.name === "EXDATE") { cur.exdateRaw.push(p); continue; }
        if (cur.props[p.name] === undefined) cur.props[p.name] = p;
    }
    if (!sawCal && !events.length) warnings.push("No parece un calendario ICS (falta BEGIN:VCALENDAR).");
    // Aplica modificaciones (RECURRENCE-ID) a su serie.
    for (const o of overrides) {
        const base = events.find(e => e.uid === o.uid && e.rule);
        if (base) base.overrides.push(o);
        else events.push(o.event);   // sin serie: se trata como evento suelto
    }
    return { events: events, warnings: warnings };
}

function finishEvent(cur, events, overrides, warnings) {
    const pr = cur.props;
    const uid = pr.UID ? pr.UID.value.trim() : "";
    const status = pr.STATUS ? pr.STATUS.value.trim().toUpperCase() : "";
    const start = pr.DTSTART ? parseDateValue(pr.DTSTART.value, pr.DTSTART.params) : null;
    if (!start) { warnings.push("Evento sin DTSTART válido" + (uid ? " (" + uid + ")" : "") + ": omitido."); return; }
    let end = null;
    if (pr.DTEND) end = parseDateValue(pr.DTEND.value, pr.DTEND.params);
    let span = null;
    if (end) span = end.date.getTime() - start.date.getTime();
    else if (pr.DURATION) span = parseDuration(pr.DURATION.value);
    if (span === null || span < 0) span = start.allDay ? DAY_MS : 0;
    if (start.allDay && span === 0) span = DAY_MS;

    const ev = {
        uid: uid || ("noid-" + events.length),
        summary: pr.SUMMARY ? unescapeText(pr.SUMMARY.value) : "(sin título)",
        location: pr.LOCATION ? unescapeText(pr.LOCATION.value) : "",
        description: pr.DESCRIPTION ? unescapeText(pr.DESCRIPTION.value) : "",
        start: start.date,
        end: new Date(start.date.getTime() + span),
        allDay: start.allDay,
        utc: start.utc,
        rule: null,
        exdates: new Set(),
        overrides: [],
        cancelled: status === "CANCELLED"
    };
    if (pr.RRULE) {
        ev.rule = parseRRule(pr.RRULE.value);
        if (!ev.rule) warnings.push("RRULE no soportada en " + ev.uid + ": se muestra solo la primera aparición.");
        else if (ev.rule.unsupported.length) warnings.push("RRULE de " + ev.uid + " con reglas no soportadas (" + ev.rule.unsupported.join(", ") + "): pueden aparecer fechas de más.");
    }
    for (const x of cur.exdateRaw) for (const v of x.value.split(",")) {
        const d = parseDateValue(v.trim(), x.params);
        if (d) ev.exdates.add(exKey(d.date, ev.allDay));
    }
    if (pr["RECURRENCE-ID"]) {
        const rid = parseDateValue(pr["RECURRENCE-ID"].value, pr["RECURRENCE-ID"].params);
        if (rid) {
            overrides.push({ uid: ev.uid, recurrenceStart: rid.date, event: ev, cancelled: ev.cancelled });
            return;
        }
    }
    events.push(ev);
}

function exKey(t, allDay) { return allDay ? Math.round(t.getTime() / DAY_MS) : t.getTime(); }

// Apariciones de un evento que se solapan con [from, to]. Devuelve [{ uid, summary, location, description, start, end, allDay, recurring }].
// Las modificadas de una serie sustituyen a la aparición original; las canceladas desaparecen.
function occurrencesIn(ev, from, to, limit) {
    const max = limit || 500;
    const out = [];
    const spanMs = ev.end.getTime() - ev.start.getTime();
    const push = (start, src, recurring) => {
        const end = new Date(start.getTime() + spanMs);
        if (end.getTime() > from.getTime() && start.getTime() < to.getTime()) out.push({
            uid: ev.uid, summary: src.summary, location: src.location, description: src.description,
            start: start, end: src.end && src !== ev ? src.end : end, allDay: ev.allDay, recurring: recurring
        });
    };
    if (!ev.rule) {
        if (!ev.cancelled) push(ev.start, ev, false);
        return out.slice(0, max);
    }
    const starts = expandStarts(ev, ev.rule, to, 5000);
    for (const s of starts) {
        if (out.length >= max) break;
        if (ev.exdates.has(exKey(s, ev.allDay))) continue;
        const mod = ev.overrides.find(o => exKey(o.recurrenceStart, ev.allDay) === exKey(s, ev.allDay));
        if (mod) {
            if (mod.cancelled) continue;
            push(mod.event.start, mod.event, true);
            continue;
        }
        if (ev.cancelled) continue;
        push(s, ev, true);
    }
    // Modificaciones que se mueven fuera de la serie: se muestran aunque la regla no las genere.
    for (const mod of ev.overrides) {
        if (mod.cancelled) continue;
        const inStarts = starts.some(s => exKey(s, ev.allDay) === exKey(mod.recurrenceStart, ev.allDay));
        if (!inStarts && mod.event.start < to && mod.event.end > from) push(mod.event.start, mod.event, true);
    }
    return out.sort((a, b) => a.start - b.start).slice(0, max);
}

// Todas las apariciones de una lista de eventos en [from, to], ordenadas por inicio.
function agenda(events, from, to, limit) {
    let out = [];
    for (const ev of events) out = out.concat(occurrencesIn(ev, from, to, limit || 500));
    return out.sort((a, b) => a.start - b.start || (a.summary < b.summary ? -1 : 1)).slice(0, limit || 500);
}

// Días (clave yyyy-mm-dd local) con al menos un evento entre from y to.
function daysWithEvents(events, from, to) {
    const keys = {};
    for (const o of agenda(events, from, to, 5000)) {
        let t = new Date(o.start.getFullYear(), o.start.getMonth(), o.start.getDate());
        const endDay = new Date(o.end.getTime() - 1);
        const last = new Date(endDay.getFullYear(), endDay.getMonth(), endDay.getDate());
        for (let guard = 0; t <= last && guard < 400; guard++) {
            keys[key(t)] = true;
            t = new Date(t.getFullYear(), t.getMonth(), t.getDate() + 1);
        }
    }
    return keys;
}
function key(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()); }

// ---------- escritura ----------

// Texto UTF-8 plegado a 75 octetos (RFC 5545 3.1).
function foldLine(line) {
    const out = [];
    let cur = "", bytes = 0;
    for (const ch of line) {
        const c = ch.codePointAt(0);
        const b = c < 0x80 ? 1 : c < 0x800 ? 2 : c < 0x10000 ? 3 : 4;
        const limit = out.length === 0 ? 75 : 74;
        if (bytes + b > limit) { out.push(cur); cur = " "; bytes = 1; }
        cur += ch; bytes += b;
    }
    out.push(cur);
    return out.join("\r\n");
}

function stampUtc(t) {
    return t.getUTCFullYear() + pad(t.getUTCMonth() + 1) + pad(t.getUTCDate()) + "T" + pad(t.getUTCHours()) + pad(t.getUTCMinutes()) + pad(t.getUTCSeconds()) + "Z";
}
function stampDate(t) { return t.getFullYear() + pad(t.getMonth() + 1) + pad(t.getDate()); }

// Evento propio -> VEVENT. ev: { uid, summary, location, description, start: Date, end: Date, allDay }
function buildVEvent(ev, nowDate) {
    const now = nowDate || new Date();
    const L = [
        "BEGIN:VEVENT",
        "UID:" + escapeText(ev.uid),
        "DTSTAMP:" + stampUtc(now)
    ];
    if (ev.allDay) {
        const s = new Date(ev.start.getFullYear(), ev.start.getMonth(), ev.start.getDate());
        const e = new Date(ev.end.getFullYear(), ev.end.getMonth(), ev.end.getDate());
        const endEx = e.getTime() > s.getTime() ? e : new Date(s.getFullYear(), s.getMonth(), s.getDate() + 1);
        L.push("DTSTART;VALUE=DATE:" + stampDate(s), "DTEND;VALUE=DATE:" + stampDate(endEx));
    } else {
        L.push("DTSTART:" + stampUtc(ev.start), "DTEND:" + stampUtc(ev.end.getTime() > ev.start.getTime() ? ev.end : new Date(ev.start.getTime() + 3600000)));
    }
    L.push("SUMMARY:" + escapeText(ev.summary || "(sin título)"));
    if (ev.location) L.push("LOCATION:" + escapeText(ev.location));
    if (ev.description) L.push("DESCRIPTION:" + escapeText(ev.description));
    L.push("END:VEVENT");
    return L.map(foldLine).join("\r\n");
}

// Calendario completo con los VEVENT dados (ya sin reglas: cada evento propio es puntual).
function buildCalendar(events, nowDate) {
    const body = events.map(e => buildVEvent(e, nowDate)).join("\r\n");
    return "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Hyprintosh//Calendario//ES\r\nCALSCALE:GREGORIAN\r\n"
        + (body ? body + "\r\n" : "") + "END:VCALENDAR\r\n";
}
