.pragma library

// Lógica pura de energía: salud de batería, potencia, estimaciones, avisos, reglas automáticas e historial.
// Los valores de sysfs llegan en µWh, µAh, µW y µV (ver SCRIPT y parseSupplies).

// Lee /sys/class/power_supply/* (ruta en $1). Solo lectura. Un bloque "== nombre type=..." por fuente
// seguido de "clave=valor". No recibe texto de usuario.
var SCRIPT = 'R="$1"; for d in "$R"/*; do [ -d "$d" ] || continue; n=${d##*/}; t=$(cat "$d/type" 2>/dev/null); echo "== $n type=$t"; for f in status online capacity energy_now energy_full energy_full_design power_now charge_now charge_full charge_full_design current_now voltage_now cycle_count charge_control_end_threshold; do [ -r "$d/$f" ] && echo "$f=$(cat "$d/$f" 2>/dev/null)"; done; done; true';

var LEVELS = [20, 10, 5];      // avisos de batería baja (%)
var HYST = 3;                  // se vuelve a avisar al subir HYST puntos por encima del nivel
var PROFILES = ["power-saver", "balanced", "performance"];

function num(v) {
    if (v === undefined || v === null || v === "") return null;
    const n = Number(v);
    return isFinite(n) ? n : null;
}

// Texto de sysfs -> [{ name, type, fields: { clave: valor } }]
function parseSupplies(text) {
    const out = [];
    let cur = null;
    for (const line of String(text || "").split("\n")) {
        if (line.startsWith("== ")) {
            const m = line.match(/^== (\S+) type=(.*)$/);
            cur = m ? { name: m[1], type: m[2].trim(), fields: {} } : null;
            if (cur) out.push(cur);
        } else if (cur) {
            const i = line.indexOf("=");
            if (i > 0) cur.fields[line.slice(0, i)] = line.slice(i + 1).trim();
        }
    }
    return out;
}

// Salud: capacidad máxima actual frente a la de diseño, en %. null si falta algún dato.
function health(fullWh, designWh) {
    if (!fullWh || !designWh || designWh <= 0) return null;
    return Math.round(fullWh / designWh * 1000) / 10;
}

function healthLabel(h) {
    if (h === null) return "Desconocida";
    if (h >= 90) return "Buena";
    if (h >= 80) return "Aceptable";
    return "Degradada";
}

// Batería normalizada a unidades legibles. Devuelve null si la fuente no es de tipo Battery.
function battery(supply) {
    if (!supply || supply.type !== "Battery") return null;
    const f = supply.fields;
    const volt = num(f.voltage_now);
    const toWh = (e, c) => e !== null ? e / 1e6
        : (c !== null && volt !== null ? c * volt / 1e12 : null);
    const nowWh = toWh(num(f.energy_now), num(f.charge_now));
    const fullWh = toWh(num(f.energy_full), num(f.charge_full));
    const designWh = toWh(num(f.energy_full_design), num(f.charge_full_design));
    const pw = num(f.power_now);
    const cur = num(f.current_now);
    const powerW = pw !== null ? pw / 1e6 : (cur !== null && volt !== null ? cur * volt / 1e12 : null);
    let percent = num(f.capacity);
    if (percent === null && nowWh !== null && fullWh) percent = Math.round(nowWh / fullWh * 100);
    const h = health(fullWh, designWh);
    return {
        name: supply.name,
        status: f.status || "Unknown",
        percent: percent,
        nowWh: nowWh,
        fullWh: fullWh,
        designWh: designWh,
        healthPct: h,
        healthLabel: healthLabel(h),
        powerW: powerW !== null ? Math.abs(powerW) : null,
        cycles: num(f.cycle_count),
        threshold: num(f.charge_control_end_threshold)
    };
}

// Fuente de red (AC/ADP) conectada. null si no hay ninguna.
function plugged(supplies) {
    const mains = supplies.filter(s => s.type === "Mains");
    if (mains.length === 0) return null;
    return mains.some(s => s.fields.online === "1");
}

function isDischarging(status) {
    return status === "Discharging";
}

// Tiempo restante en segundos, o null si no se puede estimar.
function estimateSeconds(nowWh, fullWh, powerW, status) {
    if (nowWh === null || powerW === null || powerW <= 0) return null;
    if (status === "Charging") {
        if (fullWh === null) return null;
        return Math.max(0, (fullWh - nowWh) / powerW * 3600);
    }
    if (status === "Discharging") return Math.max(0, nowWh / powerW * 3600);
    return null;
}

function formatDuration(seconds) {
    if (seconds === null || seconds === undefined || seconds <= 0) return "";
    const h = Math.floor(seconds / 3600), m = Math.round((seconds % 3600) / 60);
    return h > 0 ? h + " h " + m + " min" : m + " min";
}

// Avisos al 20, 10 y 5 %. `fired` = { "20": true, ... } (niveles ya avisados).
// Se re-arman al subir HYST puntos por encima del nivel o al cargar. Al bajar de varios a la vez,
// avisa solo del más bajo y da por avisados los demás.
function checkAlerts(percent, status, fired) {
    const next = Object.assign({}, fired || {});
    const discharging = isDischarging(status);
    for (const t of LEVELS) {
        if (next[t] && (!discharging || percent > t + HYST)) delete next[t];
    }
    let fire = null;
    if (discharging && percent !== null) {
        const crossed = LEVELS.filter(t => percent <= t);
        const pending = crossed.filter(t => !next[t]);
        if (pending.length > 0) {
            fire = Math.min(...pending);
            for (const t of crossed) next[t] = true;
        }
    }
    return { fire: fire, fired: next };
}

// Reglas de perfil. ctx: { percent, plugged, savePct, perfOnPlug }. prev: { last } (último perfil automático).
// Al bajar de savePct con batería -> "power-saver" (una vez). Al enchufar, si perfOnPlug -> "performance" (una vez).
function profileRule(ctx, prev) {
    const last = prev && prev.last ? prev.last : null;
    if (ctx.plugged === true) {
        if (ctx.perfOnPlug && last !== "performance")
            return { profile: "performance", last: "performance" };
        return { profile: null, last: last };
    }
    if (ctx.plugged === false && ctx.savePct > 0 && ctx.percent !== null
        && ctx.percent < ctx.savePct && last !== "power-saver")
        return { profile: "power-saver", last: "power-saver" };
    return { profile: null, last: last };
}

// Acción crítica: al llegar a critPct en batería ejecuta una vez. done = ya ejecutada; se re-arma al cargar o al subir HYST por encima.
// action: "notify" | "suspend" | "poweroff" | "none".
function critical(percent, status, critPct, done) {
    if (!isDischarging(status) || percent === null || percent > critPct + HYST)
        return { run: false, done: false };
    if (percent <= critPct)
        return { run: !done, done: true };
    return { run: false, done: done };     // banda de histéresis: mantiene el estado
}

function validThreshold(v) {
    const n = Number(v);
    return Number.isInteger(n) && n >= 40 && n <= 100 ? n : null;
}

function validProfile(name) {
    return PROFILES.includes(name) ? name : null;
}

// Solo rutas charge_control_end_threshold directas bajo /sys/class/power_supply.
function thresholdPath(p) {
    return /^\/sys\/class\/power_supply\/[A-Za-z0-9_.-]+\/charge_control_end_threshold$/.test(String(p)) ? p : null;
}

// Historial de carga: muestras { t (ms), pct, status }. Se conservan las de la ventana y como mucho maxLen.
function appendHistory(hist, sample, now, windowMs, maxLen) {
    const kept = (hist || []).filter(s => s.t >= now - windowMs);
    kept.push(sample);
    return kept.length > maxLen ? kept.slice(kept.length - maxLen) : kept;
}

// Puntos para un Canvas de ancho w y alto h. Eje X: tiempo dentro de la ventana, Y: 0-100 %.
function chartPoints(hist, now, windowMs, w, h) {
    return (hist || []).filter(s => s.pct !== null && s.pct !== undefined).map(s => ({
        x: w * (1 - (now - s.t) / windowMs),
        y: h * (1 - Math.max(0, Math.min(100, s.pct)) / 100),
        status: s.status
    })).filter(p => p.x >= 0 && p.x <= w);
}
