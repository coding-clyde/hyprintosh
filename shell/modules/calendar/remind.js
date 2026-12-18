.pragma library

// Recordatorios: entrada en lenguaje natural (español), recurrencias y motor de avisos.
// Todo es lógica pura sobre objetos y fechas locales: se prueba con node y no depende de Qt.
// Fechas en JSON como ISO 8601 (toISOString); las horas de pared son siempre locales.

var DAY_MS = 86400000;
var DAY_NAMES = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"];
var DAY_SHORT = ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"];
var MONTH_SHORT = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"];
var MONTH_NUM = { enero: 0, febrero: 1, marzo: 2, abril: 3, mayo: 4, junio: 5, julio: 6, agosto: 7,
                  septiembre: 8, setiembre: 8, octubre: 9, noviembre: 10, diciembre: 11 };
var NUM_WORD = { un: 1, una: 1, uno: 1, dos: 2, tres: 3, cuatro: 4, cinco: 5, seis: 6, siete: 7, ocho: 8,
                 nueve: 9, diez: 10, once: 11, doce: 12, quince: 15, veinte: 20, treinta: 30, cuarenta: 40, cincuenta: 50 };
var PART_HOUR = { manana: 9, tarde: 17, noche: 21, madrugada: 6 };
var DEFAULT_HOUR = 9;

// ---------- utilidades de fecha ----------

function atTime(d, h, mi) { return new Date(d.getFullYear(), d.getMonth(), d.getDate(), h, mi, 0, 0); }
function startOfDay(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 0, 0, 0, 0); }
function addDays(d, n) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n, d.getHours(), d.getMinutes(), 0, 0); }
function daysInMonth(y, m) { return new Date(y, m + 1, 0).getDate(); }
function isLeap(y) { return (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0; }

// Suma meses ajustando el día al último del mes (31 ene + 1 mes = 28/29 feb).
function addMonths(d, n) {
    const y = d.getFullYear(), m = d.getMonth() + n;
    const day = Math.min(d.getDate(), daysInMonth(y, m));
    return new Date(y, m, day, d.getHours(), d.getMinutes(), 0, 0);
}

function validDate(y, m, d) {
    const t = new Date(y, m, d);
    return t.getFullYear() === y && t.getMonth() === m && t.getDate() === d;
}

function dayKey(d) {
    const p = n => (n < 10 ? "0" : "") + n;
    return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate());
}

// Índice de día (lunes = múltiplo de 7 + 0) usando solo y/m/d, sin efectos de horario de verano.
function dayIndex(d) { return Math.round((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) - Date.UTC(1970, 0, 5)) / DAY_MS); }

// ---------- recurrencias ----------
// repeat: { type: "hourly"|"daily"|"weekly"|"monthly"|"yearly", interval: n, days: [0..6] (solo weekly), monthDay: n (solo monthly) }

function normRepeat(r) {
    if (!r || typeof r !== "object") return null;
    const types = ["hourly", "daily", "weekly", "monthly", "yearly"];
    if (types.indexOf(r.type) < 0) return null;
    const out = { type: r.type, interval: Math.max(1, Math.min(999, parseInt(r.interval) || 1)) };
    if (r.type === "weekly" && Array.isArray(r.days)) {
        const days = [];
        for (const x of r.days) { const n = parseInt(x); if (n >= 0 && n <= 6 && days.indexOf(n) < 0) days.push(n); }
        days.sort((a, b) => ((a + 6) % 7) - ((b + 6) % 7));
        if (days.length) out.days = days;
    }
    if (r.type === "monthly" && r.monthDay) {
        const n = parseInt(r.monthDay);
        if (n >= 1 && n <= 31) out.monthDay = n;
    }
    return out;
}

// Siguiente aparición de la serie estrictamente posterior a `after`.
// `due` es el ancla de la serie (fecha, hora y, si procede, día). Devuelve Date o null.
function nextAfter(due, repeat, after) {
    const rep = normRepeat(repeat);
    if (!rep || !(due instanceof Date) || isNaN(due)) return null;
    const n = rep.interval;
    if (due.getTime() > after.getTime() && rep.type !== "weekly") return new Date(due.getTime());

    if (rep.type === "hourly") {
        const ms = n * 3600000;
        const k = Math.floor((after.getTime() - due.getTime()) / ms) + 1;
        return new Date(due.getTime() + k * ms);
    }
    if (rep.type === "daily") {
        let k = Math.max(0, Math.floor((dayIndex(after) - dayIndex(due)) / n) - 1);
        while (addDays(due, k * n).getTime() <= after.getTime()) k++;
        return addDays(due, k * n);
    }
    if (rep.type === "weekly") {
        const days = rep.days && rep.days.length ? rep.days : [due.getDay()];
        const startDay = dayIndex(after) > dayIndex(due) ? startOfDay(after) : startOfDay(due);
        const limit = 7 * n + 14;
        for (let i = 0; i <= limit; i++) {
            const d = addDays(startDay, i);
            const c = atTime(d, due.getHours(), due.getMinutes());
            if (c.getTime() <= after.getTime() || c.getTime() < due.getTime()) continue;
            if (days.indexOf(c.getDay()) < 0) continue;
            const weeks = Math.floor(dayIndex(c) / 7) - Math.floor(dayIndex(due) / 7);
            if (weeks % n !== 0) continue;
            return c;
        }
        return null;
    }
    if (rep.type === "monthly") {
        const day = rep.monthDay || due.getDate();
        const m0 = due.getFullYear() * 12 + due.getMonth();
        const ma = after.getFullYear() * 12 + after.getMonth();
        let k = Math.max(0, Math.floor((ma - m0) / n) - 1);
        for (let guard = 0; guard < 5000; guard++, k++) {
            const mm = m0 + k * n, y = Math.floor(mm / 12), mo = mm % 12;
            const c = new Date(y, mo, Math.min(day, daysInMonth(y, mo)), due.getHours(), due.getMinutes(), 0, 0);
            if (c.getTime() > after.getTime() && c.getTime() >= due.getTime() - (rep.monthDay ? DAY_MS * 31 : 0)) return c;
        }
        return null;
    }
    // yearly
    const y0 = due.getFullYear();
    let k = Math.max(0, Math.floor((after.getFullYear() - y0) / n) - 1);
    for (let guard = 0; guard < 5000; guard++, k++) {
        const y = y0 + k * n;
        const c = new Date(y, due.getMonth(), Math.min(due.getDate(), daysInMonth(y, due.getMonth())), due.getHours(), due.getMinutes(), 0, 0);
        if (c.getTime() > after.getTime()) return c;
    }
    return null;
}

// Apariciones de un recordatorio dentro de [from, to] (máx. limit).
function occurrences(r, from, to, limit) {
    limit = limit || 400;
    const out = [];
    if (!r || !r.due) return out;
    const due = new Date(r.due);
    if (isNaN(due)) return out;
    if (!r.repeat) {
        if (due >= from && due <= to) out.push(due);
        return out;
    }
    let t = due;
    if (t < from) t = nextAfter(due, r.repeat, new Date(from.getTime() - 1));
    while (t && t <= to && out.length < limit) {
        out.push(t);
        t = nextAfter(due, r.repeat, t);
    }
    return out;
}

// ---------- análisis de lenguaje natural ----------

function deaccent(s) {
    // Misma longitud que la entrada: así las posiciones coinciden con el texto original.
    return s.toLowerCase()
        .replace(/[áàäâ]/g, "a").replace(/[éèëê]/g, "e").replace(/[íìïî]/g, "i")
        .replace(/[óòöô]/g, "o").replace(/[úùüû]/g, "u").replace(/ñ/g, "n");
}

var NUMW = "un|una|uno|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|quince|veinte|treinta|cuarenta|cincuenta";
var HOURW = "\\d{1,2}|una|un|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce";
var WDS = "lunes|martes|miercoles|jueves|viernes|sabados?|domingos?";
var MONTHS_RE = "enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|setiembre|octubre|noviembre|diciembre";

function wdIndex(s) { return { lun: 1, mar: 2, mie: 3, jue: 4, vie: 5, sab: 6, dom: 0 }[s.slice(0, 3)]; }
function numOf(tok) {
    if (tok === undefined || tok === null) return NaN;
    if (/^\d+([.,]\d+)?$/.test(tok)) return parseFloat(tok.replace(",", "."));
    return NUM_WORD[tok] !== undefined ? NUM_WORD[tok] : NaN;
}

function capitalize(s) { return s ? s.charAt(0).toUpperCase() + s.slice(1) : s; }

var START_FILLER = ["recuerdame", "recuerda", "recordarme", "recordadme", "recordatorio", "recordar", "avisame", "avisarme", "apuntame",
    "apunta", "anota", "anotame", "ponme", "pon", "que", "de", "del", "para", "a", "y", "e", "el", "la", "los", "las", "en", "por", "tengo", "tenemos", "hay", "mi", "me"];
var END_FILLER = ["a", "de", "del", "el", "la", "los", "las", "en", "para", "y", "e", "por", "que", "al", "hasta", "desde", "este", "esta", "proximo", "proxima"];

function parse(text, now) {
    now = now || new Date();
    let orig = String(text === undefined || text === null ? "" : text);
    try { orig = orig.normalize("NFC"); } catch (e) { /* sin normalize: se sigue */ }
    let work = deaccent(orig);
    const warnings = [];

    function blank(m) {
        work = work.slice(0, m.index) + " ".repeat(m[0].length) + work.slice(m.index + m[0].length);
    }
    function take(re, validate) {
        const g = new RegExp(re.source, "g");
        let m;
        while ((m = g.exec(work)) !== null) {
            const v = validate ? validate(m) : true;
            if (v !== false && v !== null && v !== undefined) { blank(m); return { m: m, v: v }; }
            if (m[0].length === 0) g.lastIndex++;
        }
        return null;
    }

    // --- prioridad ---
    let priority = 0;
    let t = take(/\b(?:urgente|muy\s+importante|importante|prioridad\s+alta|alta\s+prioridad)\b/);
    if (t) priority = 2;
    t = take(/\bprioridad\s+(media|baja)\b/);
    if (t) priority = t.m[1] === "media" ? 1 : 0;
    t = take(/!+/);
    if (t) priority = Math.max(priority, t.m[0].length >= 2 ? 2 : 1);

    // --- repetición ---
    let repeat = null;
    let monthDayRepeat = null;

    t = take(new RegExp("\\b(?:cada|todos\\s+los|todas\\s+las|los)\\s+((?:" + WDS + ")(?:\\s*(?:,|y|e)\\s*(?:" + WDS + "))*)\\b"));
    if (t) {
        const days = [];
        const re = new RegExp(WDS, "g");
        let mm;
        while ((mm = re.exec(t.m[1])) !== null) { const i = wdIndex(mm[0]); if (days.indexOf(i) < 0) days.push(i); }
        repeat = { type: "weekly", interval: 1, days: days };
    }
    if (!repeat) {
        t = take(/\b(?:de\s+lunes\s+a\s+viernes|lunes\s+a\s+viernes|entre\s+semana|dias\s+laborables|laborables)\b/);
        if (t) repeat = { type: "weekly", interval: 1, days: [1, 2, 3, 4, 5] };
    }
    if (!repeat) {
        t = take(/\b(?:cada|todos\s+los|los)\s+(?:fin(?:es)?\s+de\s+semana|findes?)\b/);
        if (t) repeat = { type: "weekly", interval: 1, days: [6, 0] };
    }
    if (!repeat) {
        t = take(new RegExp("\\b(?:el\\s+)?(?:dia\\s+)?(\\d{1,2})\\s+de\\s+cada\\s+mes\\b"), m => {
            const n = parseInt(m[1]); return n >= 1 && n <= 31 ? n : false;
        });
        if (t) { repeat = { type: "monthly", interval: 1 }; monthDayRepeat = t.v; }
    }
    if (!repeat) {
        t = take(new RegExp("\\bcada\\s+(?:(\\d+|" + NUMW + "|otro|otra)\\s+)?(dias?|semanas?|meses|mes|anos?|horas?)\\b"), m => {
            const n = m[1] === "otro" || m[1] === "otra" ? 2 : (m[1] === undefined ? 1 : numOf(m[1]));
            return isNaN(n) || n < 1 ? false : n;
        });
        if (t) {
            const unit = t.m[2];
            const type = /^dia/.test(unit) ? "daily" : /^sem/.test(unit) ? "weekly" : /^mes/.test(unit) ? "monthly" : /^ano/.test(unit) ? "yearly" : "hourly";
            repeat = { type: type, interval: t.v };
        }
    }
    if (!repeat) {
        t = take(/\b(?:todos\s+los\s+dias|a\s+diario|diariamente|todos\s+los\s+meses|mensualmente|todas\s+las\s+semanas|semanalmente|todos\s+los\s+anos|anualmente)\b/);
        if (t) {
            const w = t.m[0];
            repeat = { type: /dia|diaria/.test(w) ? "daily" : /mes/.test(w) ? "monthly" : /seman/.test(w) ? "weekly" : "yearly", interval: 1 };
        }
    }

    // --- desplazamiento relativo ("en 2 horas", "dentro de 3 días") ---
    let deltaMs = null;       // minutos/horas exactos
    let deltaDays = null;     // días/semanas
    let deltaMonths = null;   // meses/años
    const REL = "(?:en|dentro\\s+de)\\s+";

    t = take(new RegExp("\\b" + REL + "media\\s+hora\\b"));
    if (t) deltaMs = 30 * 60000;
    if (deltaMs === null) {
        t = take(new RegExp("\\b" + REL + "(?:una\\s+)?hora\\s+y\\s+media\\b"));
        if (t) deltaMs = 90 * 60000;
    }
    if (deltaMs === null) {
        t = take(new RegExp("\\b" + REL + "(\\d+|" + NUMW + ")\\s+horas?\\s+y\\s+media\\b"), m => { const n = numOf(m[1]); return isNaN(n) ? false : n; });
        if (t) deltaMs = (t.v * 60 + 30) * 60000;
    }
    if (deltaMs === null) {
        t = take(new RegExp("\\b" + REL + "(\\d+|" + NUMW + ")\\s+horas?\\s+y\\s+(\\d+)\\s*min\\w*\\b"), m => { const n = numOf(m[1]); return isNaN(n) ? false : n; });
        if (t) deltaMs = (t.v * 60 + parseInt(t.m[2])) * 60000;
    }
    if (deltaMs === null && deltaDays === null && deltaMonths === null) {
        t = take(new RegExp("\\b" + REL + "(\\d+(?:[.,]\\d+)?|" + NUMW + ")\\s*(minutos?|mins?|horas?|hrs?|h|dias?|semanas?|meses|mes|anos?)\\b"), m => {
            const n = numOf(m[1]); return isNaN(n) || n <= 0 ? false : n;
        });
        if (t) {
            const unit = t.m[2], n = t.v;
            if (/^min/.test(unit)) deltaMs = n * 60000;
            else if (/^(hora|hrs?$|h$)/.test(unit)) deltaMs = n * 3600000;
            else if (/^dia/.test(unit)) deltaDays = Math.round(n);
            else if (/^sem/.test(unit)) deltaDays = Math.round(n * 7);
            else if (/^mes/.test(unit)) deltaMonths = Math.round(n);
            else deltaMonths = Math.round(n * 12);
        }
    }

    // --- fecha explícita ---
    let date = null;          // { y|null, m, d }
    let dayOfMonthOnly = null;
    let invalidDate = false;
    t = take(new RegExp("\\b(?:el\\s+)?(?:dia\\s+)?(\\d{1,2})\\s+de\\s+(" + MONTHS_RE + ")(?:\\s+(?:de|del)\\s+(\\d{4}))?\\b"), m => {
        const d = parseInt(m[1]), mo = MONTH_NUM[m[2]];
        const y = m[3] ? parseInt(m[3]) : null;
        const ok = d >= 1 && d <= 31 && (y !== null ? validDate(y, mo, d) : d <= (mo === 1 ? 29 : daysInMonth(2001, mo)));
        if (!ok) { invalidDate = true; return false; }
        return { y: y, m: mo, d: d };
    });
    if (t) date = t.v;
    if (!date) {
        t = take(/\b(?:el\s+)?(\d{1,2})[\/-](\d{1,2})(?:[\/-](\d{4}|\d{2}))?\b/, m => {
            const d = parseInt(m[1]), mo = parseInt(m[2]) - 1;
            let y = m[3] ? parseInt(m[3]) : null;
            if (y !== null && y < 100) y += 2000;
            if (mo < 0 || mo > 11 || d < 1 || d > 31) { invalidDate = true; return false; }
            if (y !== null ? !validDate(y, mo, d) : d > (mo === 1 ? 29 : daysInMonth(2001, mo))) { invalidDate = true; return false; }
            return { y: y, m: mo, d: d };
        });
        if (t) date = t.v;
    }

    // --- día de la semana ("el viernes", "próximo lunes") ---
    let weekday = null;
    if (!date) {
        t = take(new RegExp("\\b(?:(?:el|este|proximo|el\\s+proximo)\\s+)?(" + WDS + ")(?:\\s+(?:que\\s+viene|proximo))?\\b"));
        if (t) weekday = wdIndex(t.m[1]);
    }

    // --- día del mes suelto ("el 15") ---
    if (!date && weekday === null) {
        t = take(/\bel\s+(\d{1,2})\b(?!\s*(?::|h\b))/, m => { const n = parseInt(m[1]); return n >= 1 && n <= 31 ? n : false; });
        if (t) dayOfMonthOnly = t.v;
    }

    // --- hora ---
    let time = null;   // { h, m }
    let part = null;   // manana | tarde | noche | madrugada
    const PART_SUFFIX = "(?:\\s*(?:de|por|en)\\s+la\\s+(manana|tarde|noche|madrugada)\\b|\\s+del\\s+(mediodia)\\b)?";

    function applyPart(h, p) {
        if (p === "mediodia") return h;
        if (h <= 12 && (p === "tarde" || p === "noche")) return h === 12 && p === "noche" ? 0 : (h === 12 ? 12 : h + 12);
        if (p === "madrugada" && h === 12) return 0;
        if (p === "manana" && h === 12) return 12;
        return h;
    }

    t = take(new RegExp("\\b(?:a|para)\\s+las?\\s+(" + HOURW + ")(?::(\\d{2}))?(?:\\s*(?:h|horas?)\\b)?(?:\\s+y\\s+(media|cuarto|\\d{1,2})\\b(?:\\s*min\\w*\\b)?|\\s+menos\\s+(cuarto|\\d{1,2})\\b)?" + PART_SUFFIX), m => {
        let h = numOf(m[1]); let mi = m[2] ? parseInt(m[2]) : 0;
        if (isNaN(h)) return false;
        if (m[3]) mi = m[3] === "media" ? 30 : m[3] === "cuarto" ? 15 : parseInt(m[3]);
        if (m[4]) { const less = m[4] === "cuarto" ? 15 : parseInt(m[4]); h = h - 1; mi = 60 - less; if (h < 0) h = 23; }
        if (h > 23 || mi > 59) return false;
        const p = m[5] || (m[6] ? "mediodia" : null);
        h = applyPart(h, p);
        return { h: h, m: mi, part: p };
    });
    if (!t) t = take(new RegExp("\\b(\\d{1,2}):(\\d{2})(?:\\s*(am|pm|h)\\b)?" + PART_SUFFIX.replace(/\(manana\|tarde\|noche\|madrugada\)/, "(manana|tarde|noche|madrugada)")), m => {
        let h = parseInt(m[1]); const mi = parseInt(m[2]);
        if (h > 23 || mi > 59) return false;
        if (m[3] === "pm" && h < 12) h += 12;
        if (m[3] === "am" && h === 12) h = 0;
        const p = m[4] || null;
        if (p && !m[3]) h = applyPart(h, p);
        return { h: h, m: mi, part: p };
    });
    if (!t) t = take(/\b(\d{1,2})\s*(am|pm|a\.?m\.?|p\.?m\.?)(?![a-z])/, m => {
        let h = parseInt(m[1]);
        if (h < 1 || h > 12) return false;
        const pm = m[2].charAt(0) === "p";
        if (pm && h < 12) h += 12;
        if (!pm && h === 12) h = 0;
        return { h: h, m: 0, part: null };
    });
    if (!t) t = take(/\b(\d{1,2})\s*h\b/, m => { const h = parseInt(m[1]); return h <= 23 ? { h: h, m: 0, part: null } : false; });
    if (!t) t = take(/\b(mediodia|medianoche)\b/, m => ({ h: m[1] === "mediodia" ? 12 : 0, m: 0, part: null }));
    if (t) { time = { h: t.v.h, m: t.v.m }; part = t.v.part; }

    // --- partes del día y palabras de día ---
    let dayOffset = null;
    let explicitToday = false;
    t = take(/\b(?:por|de|en)\s+la\s+(manana|tarde|noche|madrugada)\b/);
    if (t) part = part || t.m[1];
    t = take(/\besta\s+(manana|tarde|noche|madrugada)\b/);
    if (t) { dayOffset = 0; explicitToday = true; part = part || t.m[1]; }
    t = take(/\bpasado\s+manana\b/);
    if (t) dayOffset = 2;
    if (dayOffset === null) {
        t = take(/\bmanana\b/);
        if (t) dayOffset = 1;
    }
    if (dayOffset === null) {
        t = take(/\bhoy\b/);
        if (t) { dayOffset = 0; explicitToday = true; }
    }
    if (!time && part) time = { h: PART_HOUR[part], m: 0 };

    // --- título: lo que quede del texto original ---
    const chars = [];
    for (let i = 0; i < orig.length; i++) chars.push(work.charAt(i) === " " && orig.charAt(i) !== " " ? " " : orig.charAt(i));
    // Los huecos que dejó una extracción se tratan como espacios; el resto conserva su caja original.
    let words = chars.join("").split(/\s+/).filter(w => w.length);
    const clean = w => deaccent(w).replace(/^[^a-z0-9]+|[^a-z0-9]+$/g, "");
    while (words.length && START_FILLER.indexOf(clean(words[0])) >= 0) words.shift();
    while (words.length && END_FILLER.indexOf(clean(words[words.length - 1])) >= 0) words.pop();
    let title = words.join(" ").replace(/^[\s,.;:\-–—]+|[\s,.;:\-–—]+$/g, "");
    title = capitalize(title);

    // --- resolución de la fecha ---
    let due = null;
    const hasTime = time !== null;
    const H = hasTime ? time.h : DEFAULT_HOUR, M = hasTime ? time.m : 0;

    if (deltaMs !== null) {
        due = new Date(now.getTime() + deltaMs);
        due.setSeconds(0, 0);
    } else if (deltaDays !== null || deltaMonths !== null) {
        let b = deltaMonths !== null ? addMonths(now, deltaMonths) : addDays(now, deltaDays);
        due = hasTime ? atTime(b, H, M) : new Date(b.getFullYear(), b.getMonth(), b.getDate(), now.getHours(), now.getMinutes(), 0, 0);
    } else if (date) {
        let y = date.y;
        if (y === null) {
            // Sin año: este año si no ha pasado; si no, el siguiente (con 29-feb → siguiente bisiesto).
            y = now.getFullYear();
            for (let k = 0; k < 9; k++, y++) {
                if (!validDate(y, date.m, date.d)) continue;
                const cand = atTime(new Date(y, date.m, date.d), H, M);
                const dayOk = hasTime ? cand.getTime() > now.getTime() : startOfDay(cand).getTime() >= startOfDay(now).getTime();
                if (dayOk) break;
            }
        }
        due = atTime(new Date(y, date.m, date.d), H, M);
    } else if (weekday !== null) {
        let diff = (weekday - now.getDay() + 7) % 7;
        let cand = atTime(addDays(startOfDay(now), diff), H, M);
        if (cand.getTime() <= now.getTime() && !(diff === 0 && !hasTime && false)) cand = atTime(addDays(startOfDay(now), diff + 7), H, M);
        due = cand;
    } else if (dayOfMonthOnly !== null) {
        let y = now.getFullYear(), mo = now.getMonth();
        for (let k = 0; k < 14; k++) {
            if (validDate(y, mo, dayOfMonthOnly)) {
                const cand = atTime(new Date(y, mo, dayOfMonthOnly), H, M);
                const ok = hasTime ? cand.getTime() > now.getTime() : startOfDay(cand).getTime() >= startOfDay(now).getTime();
                if (ok) { due = cand; break; }
            }
            mo++; if (mo > 11) { mo = 0; y++; }
        }
    } else if (dayOffset !== null) {
        due = atTime(addDays(startOfDay(now), dayOffset), H, M);
    } else if (hasTime && !repeat) {
        // Solo hora: hoy si queda por llegar; si ya pasó, mañana.
        let cand = atTime(now, H, M);
        if (cand.getTime() <= now.getTime()) cand = atTime(addDays(startOfDay(now), 1), H, M);
        due = cand;
    }

    // --- recurrencia: primera aparición ---
    if (repeat) {
        if (repeat.type === "monthly" && monthDayRepeat) repeat.monthDay = monthDayRepeat;
        else if (repeat.type === "monthly" && dayOfMonthOnly !== null && !date) repeat.monthDay = dayOfMonthOnly;
        repeat = normRepeat(repeat);
        if (repeat.type === "hourly" && !due) {
            due = new Date(now.getTime() + repeat.interval * 3600000);
            due.setSeconds(0, 0);
        } else {
            let start = due;
            if (!start) start = atTime(now, H, M);
            if (repeat.type === "monthly" && repeat.monthDay && !date) {
                start = atTime(new Date(now.getFullYear(), now.getMonth(), Math.min(repeat.monthDay, daysInMonth(now.getFullYear(), now.getMonth()))), H, M);
            }
            due = nextAfter(start, repeat, new Date(now.getTime()));
            if (due && start.getTime() > now.getTime() && (repeat.type !== "weekly" || !repeat.days || repeat.days.indexOf(start.getDay()) >= 0) && !(repeat.type === "monthly" && repeat.monthDay && start.getDate() !== repeat.monthDay)) due = start;
        }
    }

    if (invalidDate && !date) warnings.push("Fecha no válida");
    if (due && !repeat && due.getTime() < now.getTime() - 59000) warnings.push("La fecha ya pasó");
    if (title === "") warnings.push("Falta el texto del recordatorio");

    const out = { ok: title !== "", title: title, due: due, repeat: repeat, priority: priority, hasTime: hasTime || deltaMs !== null, warnings: warnings };
    out.summary = summarize(out, now);
    return out;
}

// ---------- texto en español ----------

function pad2(n) { return (n < 10 ? "0" : "") + n; }
function hhmm(d) { return pad2(d.getHours()) + ":" + pad2(d.getMinutes()); }

function formatDue(d, now) {
    if (!d) return "Sin fecha";
    now = now || new Date();
    const diff = dayIndex(d) - dayIndex(now);
    let day;
    if (diff === 0) day = "hoy";
    else if (diff === 1) day = "mañana";
    else if (diff === -1) day = "ayer";
    else if (diff > 1 && diff < 7) day = DAY_NAMES[d.getDay()];
    else day = DAY_SHORT[d.getDay()] + " " + d.getDate() + " " + MONTH_SHORT[d.getMonth()] + (d.getFullYear() !== now.getFullYear() ? " " + d.getFullYear() : "");
    return day + " " + hhmm(d);
}

function describeRepeat(r) {
    r = normRepeat(r);
    if (!r) return "";
    const n = r.interval;
    if (r.type === "hourly") return n === 1 ? "cada hora" : "cada " + n + " horas";
    if (r.type === "daily") return n === 1 ? "cada día" : "cada " + n + " días";
    if (r.type === "weekly") {
        if (r.days && r.days.length) {
            const d = r.days;
            if (n === 1 && d.length === 5 && [1, 2, 3, 4, 5].every(x => d.indexOf(x) >= 0)) return "de lunes a viernes";
            if (n === 1 && d.length === 2 && d.indexOf(6) >= 0 && d.indexOf(0) >= 0) return "fines de semana";
            const names = d.map(x => DAY_NAMES[x]);
            const list = names.length > 1 ? names.slice(0, -1).join(", ") + " y " + names[names.length - 1] : names[0];
            return (n === 1 ? "cada " : "cada " + n + " semanas: ") + list;
        }
        return n === 1 ? "cada semana" : "cada " + n + " semanas";
    }
    if (r.type === "monthly") return (n === 1 ? "cada mes" : "cada " + n + " meses") + (r.monthDay ? " (día " + r.monthDay + ")" : "");
    return n === 1 ? "cada año" : "cada " + n + " años";
}

function summarize(p, now) {
    const parts = [];
    parts.push(p.due ? formatDue(p.due, now) : "Sin fecha");
    if (p.repeat) parts.push(describeRepeat(p.repeat));
    if (p.priority === 2) parts.push("prioridad alta");
    else if (p.priority === 1) parts.push("prioridad media");
    return parts.join(" · ");
}

// ---------- motor de avisos ----------
// Recordatorio: { id, title, notes, list, priority, due: ISO|null, repeat, done, doneAt, snoozedUntil: ISO|null, firedKey: string|null }

function effectiveTime(r) {
    if (r.snoozedUntil) { const s = new Date(r.snoozedUntil); if (!isNaN(s)) return s; }
    if (r.due) { const d = new Date(r.due); if (!isNaN(d)) return d; }
    return null;
}

// Los que hay que avisar ahora: pendientes, con hora efectiva alcanzada y aún sin avisar para esa hora.
function dueNow(items, now) {
    const out = [];
    for (const r of items) {
        if (r.done) continue;
        const e = effectiveTime(r);
        if (!e || e.getTime() > now.getTime()) continue;
        if (r.firedKey === e.toISOString()) continue;
        out.push(r);
    }
    out.sort((a, b) => effectiveTime(a) - effectiveTime(b));
    return out;
}

// Separa los avisos normales de los perdidos (hora efectiva anterior a now - graceMs).
function classify(list, now, graceMs) {
    graceMs = graceMs === undefined ? 120000 : graceMs;
    const missed = [], fresh = [];
    for (const r of list) (effectiveTime(r).getTime() < now.getTime() - graceMs ? missed : fresh).push(r);
    return { missed: missed, fresh: fresh };
}

// Cambios a aplicar al avisar: marca el aviso y, si se repite, adelanta la serie.
// La clave de aviso es siempre la hora de vencimiento original (no la de la posposición):
// así, tras avisar de una posposición, la hora original ya avisada no vuelve a sonar.
function fired(r, now) {
    const e = effectiveTime(r);
    const anchor = r.due && !isNaN(new Date(r.due)) ? new Date(r.due) : e;
    const patch = { firedKey: anchor.toISOString(), snoozedUntil: null };
    if (r.repeat && r.due) {
        const n = nextAfter(anchor, r.repeat, now);
        if (n) patch.due = n.toISOString();
    }
    return patch;
}

// Completar: las repetitivas pasan a la siguiente aparición; el resto queda hecho.
function completed(r, now) {
    if (r.repeat && r.due) {
        const after = new Date(Math.max(now.getTime(), new Date(r.due).getTime()));
        const n = nextAfter(new Date(r.due), r.repeat, after);
        if (n) return { due: n.toISOString(), firedKey: null, snoozedUntil: null, lastDone: now.toISOString() };
    }
    return { done: true, doneAt: now.toISOString(), snoozedUntil: null };
}

function snoozed(r, minutes, now) {
    const v = parseInt(minutes);
    const m = isNaN(v) ? 15 : Math.max(1, Math.min(7 * 24 * 60, v));
    return { snoozedUntil: new Date(now.getTime() + m * 60000).toISOString(), firedKey: null, done: false };
}

function newId(now, rnd) {
    return "r" + now.getTime().toString(36) + Math.floor((rnd === undefined ? Math.random() : rnd) * 1e6).toString(36);
}

// Normaliza lo leído de disco: descarta lo que no sirva y rellena campos.
function sanitize(items) {
    const out = [];
    if (!Array.isArray(items)) return out;
    for (const r of items) {
        if (!r || typeof r !== "object" || typeof r.title !== "string" || r.title.trim() === "") continue;
        const due = r.due && !isNaN(new Date(r.due)) ? new Date(r.due).toISOString() : null;
        out.push({
            id: typeof r.id === "string" && /^[A-Za-z0-9_-]{1,40}$/.test(r.id) ? r.id : newId(new Date()),
            title: r.title.trim().slice(0, 300),
            notes: typeof r.notes === "string" ? r.notes.slice(0, 2000) : "",
            list: typeof r.list === "string" && r.list.trim() ? r.list.trim().slice(0, 40) : "Recordatorios",
            priority: Math.max(0, Math.min(2, parseInt(r.priority) || 0)),
            due: due,
            repeat: normRepeat(r.repeat),
            done: r.done === true,
            doneAt: r.doneAt || null,
            snoozedUntil: r.snoozedUntil && !isNaN(new Date(r.snoozedUntil)) ? new Date(r.snoozedUntil).toISOString() : null,
            firedKey: typeof r.firedKey === "string" ? r.firedKey : null
        });
    }
    return out;
}

// Para vistas: "overdue" | "today" | "upcoming" | "nodate" | "done"
function bucket(r, now) {
    if (r.done) return "done";
    const e = r.due ? new Date(r.due) : null;
    if (!e) return "nodate";
    if (dayIndex(e) === dayIndex(now)) return e.getTime() < now.getTime() ? "overdue" : "today";
    return e.getTime() < now.getTime() ? "overdue" : "upcoming";
}
