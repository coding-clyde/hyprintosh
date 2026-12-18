.pragma library

// Automatizaciones de Hyprintosh: modelo, validación y decisión de disparo. Js puro, probado con node.
// Modelo: { id, nombre, icono, disparador: { tipo, ... }, acciones: [] }
// Tipos de disparador:
//   manual                      solo con "Probar" o desde el asistente
//   hora        { hora: "HH:MM", dias: [1..7] }   (1 = lunes, 7 = domingo)
//   cargador    { evento: "conectar" | "desconectar" }
//   wifi        { ssid }        al pasar a estar conectado a esa red
//   app         { clase }       al abrirse una ventana de esa clase (clase de Hyprland)
//   dispositivo { nombre }      al pasar a estar alcanzable un dispositivo KDE Connect
//   inicio                      al iniciar la sesión (una vez)

var TRIGGERS = [
    { value: "manual", text: "Manual" },
    { value: "hora", text: "A una hora" },
    { value: "cargador", text: "Al cambiar el cargador" },
    { value: "wifi", text: "Al conectar a una Wi-Fi" },
    { value: "app", text: "Al abrir una app" },
    { value: "dispositivo", text: "Al conectar un dispositivo" },
    { value: "inicio", text: "Al iniciar sesión" }
];

var DAY_NAMES = ["", "lun", "mar", "mié", "jue", "vie", "sáb", "dom"];
var ALL_DAYS = [1, 2, 3, 4, 5, 6, 7];

function triggerTypes() { return TRIGGERS.map(function (t) { return t.value; }); }

function isTime(t) { return /^([01]?\d|2[0-3]):[0-5]\d$/.test(String(t || "")); }

// Normaliza el disparador. Devuelve null si le falta un dato obligatorio o el tipo no existe.
function sanitizeTrigger(d) {
    if (!d || typeof d !== "object") return null;
    var t = d.tipo;
    switch (t) {
    case "manual": case "inicio": return { tipo: t };
    case "hora": {
        if (!isTime(d.hora)) return null;
        var hh = String(d.hora).split(":");
        var dias = Array.isArray(d.dias) ? d.dias.map(Number).filter(function (n) { return ALL_DAYS.indexOf(n) >= 0; }) : ALL_DAYS;
        dias = dias.filter(function (n, i) { return dias.indexOf(n) === i; }).sort(function (a, b) { return a - b; });
        if (dias.length === 0) return null;
        return { tipo: t, hora: String(parseInt(hh[0], 10)).padStart(2, "0") + ":" + hh[1], dias: dias };
    }
    case "cargador": return (d.evento === "conectar" || d.evento === "desconectar") ? { tipo: t, evento: d.evento } : null;
    case "wifi": return nonEmpty(d.ssid) ? { tipo: t, ssid: String(d.ssid).trim() } : null;
    case "app": return nonEmpty(d.clase) ? { tipo: t, clase: String(d.clase).trim() } : null;
    case "dispositivo": return nonEmpty(d.nombre) ? { tipo: t, nombre: String(d.nombre).trim() } : null;
    }
    return null;
}

function nonEmpty(s) { return typeof s === "string" && s.trim() !== ""; }

// Normaliza una automatización cruda (p. ej. del JSON). null si no tiene forma de automatización.
function normalize(raw) {
    if (!raw || typeof raw !== "object") return null;
    var trig = sanitizeTrigger(raw.disparador);
    return {
        id: nonEmpty(raw.id) ? String(raw.id) : "",
        nombre: nonEmpty(raw.nombre) ? String(raw.nombre).trim().slice(0, 60) : "",
        icono: nonEmpty(raw.icono) ? String(raw.icono) : "system-run",
        disparador: trig || { tipo: "manual" },
        trigValid: trig !== null,
        acciones: Array.isArray(raw.acciones) ? raw.acciones.slice() : []
    };
}

// Error en español o null. validateActions(list) -> [{ index, error }] (de actions.js).
function validate(auto, validateActions) {
    if (!auto || typeof auto !== "object") return "Automatización no válida";
    if (!nonEmpty(auto.nombre)) return "Falta el nombre";
    if (!sanitizeTrigger(auto.disparador)) return "Disparador incompleto";
    if (!Array.isArray(auto.acciones) || auto.acciones.length === 0) return "Añade al menos una acción";
    var errs = validateActions ? validateActions(auto.acciones) : [];
    if (errs.length > 0) return errs[0].index >= 0 ? "Acción " + (errs[0].index + 1) + ": " + errs[0].error : errs[0].error;
    return null;
}

function daysText(dias) {
    var d = (dias || ALL_DAYS).slice().sort(function (a, b) { return a - b; });
    if (d.join() === "1,2,3,4,5,6,7") return "todos los días";
    if (d.join() === "1,2,3,4,5") return "lun–vie";
    if (d.join() === "6,7") return "sáb y dom";
    return d.map(function (n) { return DAY_NAMES[n]; }).join(", ");
}

function describeTrigger(d) {
    switch (d && d.tipo) {
    case "hora": return "A las " + d.hora + " (" + daysText(d.dias) + ")";
    case "cargador": return d.evento === "conectar" ? "Al conectar el cargador" : "Al desconectar el cargador";
    case "wifi": return "Al conectar a «" + d.ssid + "»";
    case "app": return "Al abrir «" + d.clase + "»";
    case "dispositivo": return "Al conectar «" + d.nombre + "»";
    case "inicio": return "Al iniciar sesión";
    }
    return "Manual";
}

// "HH:MM" del minuto actual, para no disparar dos veces en el mismo minuto.
function minuteKey(now) { return now.dateKey + " " + String(now.hour).padStart(2, "0") + ":" + String(now.minute).padStart(2, "0"); }

// Lectura de `nmcli -t -f ACTIVE,SSID dev wifi`: "yes:Casa", "no:Otra\:red". Devuelve el SSID activo o "".
function parseWifi(text) {
    var lines = String(text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var cut = lines[i].indexOf(":");
        if (cut < 0) continue;
        if (lines[i].slice(0, cut) === "yes") return lines[i].slice(cut + 1).replace(/\\:/g, ":");
    }
    return "";
}

// Lectura de `hyprctl -j clients`: clases únicas de las ventanas abiertas. Si el JSON no sirve, [].
function parseClasses(text) {
    var list;
    try { list = JSON.parse(String(text || "[]")); } catch (e) { return []; }
    if (!Array.isArray(list)) return [];
    var out = [];
    list.forEach(function (c) {
        var k = c && typeof c.class === "string" ? c.class : "";
        if (k && out.indexOf(k) < 0) out.push(k);
    });
    return out;
}

function lower(s) { return String(s || "").toLowerCase(); }

function initialState() { return { init: false, ac: null, ssid: "", classes: [], devices: [], fired: {} }; }

// Decide qué automatizaciones disparar ahora.
//   autos: lista normalizada. state: estado previo (initialState la primera vez).
//   env:   { ac: bool, ssid: string, classes: [clases], devices: [nombres de dispositivos alcanzables] }
//   now:   { hour, minute, weekday (1=lun..7=dom), dateKey: "AAAA-MM-DD" }
// Devuelve { fire: [automatizaciones], state: nuevoEstado }. Los cambios no disparan en la primera lectura
// (sería un falso "conectado" al arrancar); sólo "inicio" dispara en ella.
function evaluate(autos, state, env, now) {
    var st = state || initialState();
    var fired = Object.assign({}, st.fired);
    var out = [];
    var first = !st.init;
    var key = minuteKey(now);
    var ssid = lower(env.ssid);
    var classes = (env.classes || []).map(lower);
    var devices = (env.devices || []).map(lower);

    (autos || []).forEach(function (a) {
        var d = a.disparador || {};
        var hit = false;
        switch (d.tipo) {
        case "inicio": hit = first; break;
        case "hora":
            if (d.hora === String(now.hour).padStart(2, "0") + ":" + String(now.minute).padStart(2, "0")
                && (d.dias || ALL_DAYS).indexOf(now.weekday) >= 0 && fired[a.id] !== now.dateKey + " " + d.hora) {
                hit = true; fired[a.id] = now.dateKey + " " + d.hora;
            }
            break;
        case "cargador":
            if (!first && st.ac !== null && env.ac !== st.ac)
                hit = d.evento === (env.ac ? "conectar" : "desconectar");
            break;
        case "wifi":
            hit = !first && nonEmptyStr(env.ssid) && ssid !== lower(st.ssid) && ssid === lower(d.ssid);
            break;
        case "app":
            hit = !first && classes.indexOf(lower(d.clase)) >= 0 && (st.classes || []).map(lower).indexOf(lower(d.clase)) < 0;
            break;
        case "dispositivo":
            hit = !first && devices.indexOf(lower(d.nombre)) >= 0 && (st.devices || []).map(lower).indexOf(lower(d.nombre)) < 0;
            break;
        }
        if (hit) out.push(a);
    });

    // Un mismo lote no repite la misma automatización (p. ej. dos eventos a la vez).
    out = out.filter(function (a, i) { return out.findIndex(function (b) { return b.id === a.id; }) === i; });

    return {
        fire: out,
        state: { init: true, ac: env.ac, ssid: env.ssid || "", classes: classes.slice(), devices: devices.slice(), fired: fired }
    };
}

function nonEmptyStr(s) { return typeof s === "string" && s !== ""; }

// Identificador nuevo; 'taken' evita colisiones con los ya existentes.
function newId(seed, taken) {
    var base = "auto-" + Math.floor(seed).toString(36);
    var id = base, n = 2;
    while ((taken || []).indexOf(id) >= 0) id = base + "-" + (n++);
    return id;
}

// Mueve un elemento de la lista: dir = -1 (subir) o 1 (bajar). Devuelve una copia.
function move(list, index, dir) {
    var out = list.slice();
    var j = index + dir;
    if (index < 0 || index >= out.length || j < 0 || j >= out.length) return out;
    var t = out[index]; out[index] = out[j]; out[j] = t;
    return out;
}

// Mueve la acción de la posición i a i+dir dentro de auto.acciones; devuelve una copia del automatismo.
function moveAction(auto, i, dir) {
    return Object.assign({}, auto, { acciones: move(auto.acciones, i, dir) });
}

function removeAction(auto, i) {
    return Object.assign({}, auto, { acciones: auto.acciones.filter(function (_, k) { return k !== i; }) });
}

