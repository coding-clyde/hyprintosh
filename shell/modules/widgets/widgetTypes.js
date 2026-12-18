.pragma library

// Tipos de widget personalizados y normalización de sus instancias (~/.config/hyprintosh/widgets.json).
// Los cuatro widgets originales (reloj, calendario, multimedia, sistema) siguen en Settings.options.widgetsOn.

var TYPES = {
    reloj:         { label: "Reloj", file: "ClockWidget.qml", w: 240, h: 110, styles: ["digital", "fecha", "minimal"] },
    agenda:        { label: "Agenda de hoy", file: "AgendaWidget.qml", w: 260, h: 230 },
    recordatorios: { label: "Recordatorios", file: "ReminderWidget.qml", w: 260, h: 230 },
    nota:          { label: "Nota rápida", file: "NoteWidget.qml", w: 240, h: 180 },
    bateria:       { label: "Batería", file: "BatteryWidget.qml", w: 200, h: 96 },
    rendimiento:   { label: "CPU y memoria", file: "StatsWidget.qml", w: 280, h: 170 }
};
var SCALES = [0.75, 1, 1.25, 1.5];
var OPACITIES = [0.4, 0.7, 0.9, 1];
var MAX_INSTANCES = 30;

function typeIds() { return Object.keys(TYPES); }
function isType(t) { return typeof t === "string" && Object.prototype.hasOwnProperty.call(TYPES, t); }

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

// Escala al valor más cercano de SCALES.
function nearest(v, list, fallback) {
    const n = parseFloat(v);
    if (isNaN(n)) return fallback;
    let best = list[0];
    for (const x of list) if (Math.abs(x - n) < Math.abs(best - n)) best = x;
    return best;
}

function newId(now, rnd) {
    return "w" + now.getTime().toString(36) + Math.floor((rnd === undefined ? Math.random() : rnd) * 1e6).toString(36);
}

// Posición inicial sin solaparse del todo: en cascada según cuántas instancias hay.
function newInstance(type, now, count, rnd) {
    const n = count || 0;
    return {
        id: newId(now || new Date(), rnd),
        type: type,
        x: 80 + (n % 6) * 30,
        y: 160 + (n % 6) * 30,
        scale: 1,
        opacity: 0.9,
        style: isType(type) && TYPES[type].styles ? TYPES[type].styles[0] : "",
        text: ""
    };
}

// Lo leído de disco: descarta tipos desconocidos e ids inválidos, acota valores.
function sanitize(list) {
    const out = [];
    if (!Array.isArray(list)) return out;
    const seen = {};
    for (const r of list) {
        if (!r || typeof r !== "object" || !isType(r.type)) continue;
        const id = typeof r.id === "string" && /^[A-Za-z0-9_-]{1,40}$/.test(r.id) && !seen[r.id] ? r.id : newId(new Date());
        seen[id] = true;
        const t = TYPES[r.type];
        out.push({
            id: id,
            type: r.type,
            x: clamp(Math.round(Number(r.x) || 0), 0, 10000),
            y: clamp(Math.round(Number(r.y) || 0), 0, 10000),
            scale: nearest(r.scale, SCALES, 1),
            opacity: nearest(r.opacity, OPACITIES, 0.9),
            style: t.styles && t.styles.indexOf(r.style) >= 0 ? r.style : (t.styles ? t.styles[0] : ""),
            text: typeof r.text === "string" ? r.text.slice(0, 5000) : ""
        });
        if (out.length >= MAX_INSTANCES) break;
    }
    return out;
}

// Aplica un cambio parcial validado a una instancia. Devuelve la instancia nueva.
function patched(inst, patch) {
    const p = Object.assign({}, inst);
    if (patch.x !== undefined) p.x = clamp(Math.round(Number(patch.x) || 0), 0, 10000);
    if (patch.y !== undefined) p.y = clamp(Math.round(Number(patch.y) || 0), 0, 10000);
    if (patch.scale !== undefined) p.scale = nearest(patch.scale, SCALES, inst.scale);
    if (patch.opacity !== undefined) p.opacity = nearest(patch.opacity, OPACITIES, inst.opacity);
    if (patch.style !== undefined && TYPES[inst.type].styles && TYPES[inst.type].styles.indexOf(patch.style) >= 0) p.style = patch.style;
    if (patch.text !== undefined) p.text = String(patch.text).slice(0, 5000);
    return p;
}
