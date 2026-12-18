.pragma library

// Vocabulario compartido de acciones de Hyprintosh (Shortcuts y Asistente).
// Esta capa es pura: describe, valida y decide; la ejecución real está en Actions.qml.
//
// category: system | apps | windows | devices | commands   (la lista de permisos del asistente)
// risk:     low | medium | danger                           (danger exige confirmación en el asistente)

var PANELS = [
    { value: "finder", text: "Finder" }, { value: "notes", text: "Notas" }, { value: "gallery", text: "Galería" },
    { value: "settings", text: "Ajustes" }, { value: "activity", text: "Monitor de actividad" },
    { value: "launchpad", text: "Launchpad" }, { value: "missioncontrol", text: "Mission Control" },
    { value: "clipboard", text: "Portapapeles" }, { value: "screenshot", text: "Captura" },
    { value: "calendar", text: "Calendario" }, { value: "spotlight", text: "Spotlight" },
    { value: "controlcenter", text: "Centro de control" }, { value: "notifications", text: "Notificaciones" },
    { value: "assistant", text: "Asistente" }
];

var SNAP_POSITIONS = ["left", "right", "top", "bottom", "top-left", "top-right", "bottom-left", "bottom-right",
    "third-left", "third-center", "third-right", "twothirds-left", "twothirds-right", "maximize", "center"];
var SNAP_TEXT = {
    "left": "Mitad izquierda", "right": "Mitad derecha", "top": "Mitad superior", "bottom": "Mitad inferior",
    "top-left": "Cuarto sup. izq.", "top-right": "Cuarto sup. der.", "bottom-left": "Cuarto inf. izq.", "bottom-right": "Cuarto inf. der.",
    "third-left": "Tercio izquierdo", "third-center": "Tercio central", "third-right": "Tercio derecho",
    "twothirds-left": "Dos tercios izq.", "twothirds-right": "Dos tercios der.", "maximize": "Maximizar", "center": "Centrar"
};

function choices(values, texts) { return values.map(function (v) { return { value: v, text: texts[v] || v }; }); }

var COND_KINDS = [
    { value: "onBattery", text: "Funciona con batería" },
    { value: "batteryBelow", text: "Batería por debajo de (%)" },
    { value: "timeBetween", text: "Hora entre (HH:MM-HH:MM)" },
    { value: "weekday", text: "Día de la semana (1=lunes … 7=domingo)" },
    { value: "wifi", text: "Conectado a la red Wi-Fi" },
    { value: "dnd", text: "No molestar activado" },
    { value: "mode", text: "Modo activo (game/presentation)" },
    { value: "appActive", text: "App activa (clase)" }
];

var CATALOG = {
    command: { label: "Ejecutar comando", category: "commands", risk: "danger", icon: "utilities-terminal",
        fields: [
            { key: "cmd", label: "Comando", kind: "text", default: "" },
            { key: "shell", label: "Usar shell (tuberías, variables, $HOME)", kind: "bool", default: false },
            { key: "wait", label: "Esperar a que termine", kind: "bool", default: false }
        ] },
    openApp: { label: "Abrir aplicación", category: "apps", risk: "low", icon: "application-x-executable",
        fields: [{ key: "app", label: "Nombre o id (.desktop)", kind: "text", default: "" }] },
    openUrl: { label: "Abrir URL", category: "apps", risk: "low", icon: "internet-web-browser",
        fields: [{ key: "url", label: "URL (http, https o mailto)", kind: "text", default: "https://" }] },
    openFile: { label: "Abrir archivo o carpeta", category: "apps", risk: "low", icon: "document-open",
        fields: [{ key: "path", label: "Ruta (admite ~)", kind: "text", default: "~/" }] },
    panel: { label: "Mostrar panel o app", category: "windows", risk: "low", icon: "view-app-grid",
        fields: [{ key: "name", label: "Panel", kind: "choice", choices: PANELS, default: "finder" }] },
    notify: { label: "Mostrar notificación", category: "system", risk: "low", icon: "preferences-system-notifications",
        fields: [
            { key: "title", label: "Título", kind: "text", default: "Hyprintosh" },
            { key: "body", label: "Mensaje", kind: "text", default: "" },
            { key: "urgency", label: "Urgencia", kind: "choice", default: "normal",
              choices: [{ value: "low", text: "Baja" }, { value: "normal", text: "Normal" }, { value: "critical", text: "Crítica" }] }
        ] },
    volume: { label: "Volumen", category: "system", risk: "low", icon: "audio-volume-high",
        fields: [
            { key: "mode", label: "Acción", kind: "choice", default: "set",
              choices: [{ value: "set", text: "Fijar" }, { value: "up", text: "Subir" }, { value: "down", text: "Bajar" },
                        { value: "mute", text: "Silenciar" }, { value: "unmute", text: "Quitar silencio" }, { value: "toggle", text: "Alternar silencio" }] },
            { key: "value", label: "Valor (%)", kind: "number", default: 50, min: 0, max: 100, showIf: { key: "mode", in: ["set", "up", "down"] } }
        ] },
    brightness: { label: "Brillo", category: "system", risk: "low", icon: "display-brightness",
        fields: [
            { key: "mode", label: "Acción", kind: "choice", default: "set",
              choices: [{ value: "set", text: "Fijar" }, { value: "up", text: "Subir" }, { value: "down", text: "Bajar" }] },
            { key: "value", label: "Valor (%)", kind: "number", default: 70, min: 1, max: 100 }
        ] },
    dnd: { label: "No molestar", category: "system", risk: "low", icon: "notifications-disabled",
        fields: [{ key: "mode", label: "Acción", kind: "choice", default: "on",
                   choices: [{ value: "on", text: "Activar" }, { value: "off", text: "Desactivar" }, { value: "toggle", text: "Alternar" }] }] },
    mode: { label: "Modo juego / presentación", category: "system", risk: "low", icon: "applications-games",
        fields: [{ key: "name", label: "Modo", kind: "choice", default: "game",
                   choices: [{ value: "game", text: "Juego" }, { value: "presentation", text: "Presentación" }, { value: "off", text: "Salir del modo" }] }] },
    theme: { label: "Tema claro/oscuro", category: "system", risk: "low", icon: "preferences-desktop-theme",
        fields: [{ key: "mode", label: "Tema", kind: "choice", default: "toggle",
                   choices: [{ value: "dark", text: "Oscuro" }, { value: "light", text: "Claro" }, { value: "toggle", text: "Alternar" }] }] },
    profile: { label: "Aplicar perfil de escritorio", category: "system", risk: "low", icon: "preferences-desktop",
        fields: [{ key: "name", label: "Nombre del perfil", kind: "text", default: "" }] },
    snap: { label: "Ajustar ventana (Snap)", category: "windows", risk: "low", icon: "view-split-left-right",
        fields: [{ key: "position", label: "Posición", kind: "choice", default: "left", choices: choices(SNAP_POSITIONS, SNAP_TEXT) }] },
    wallpaper: { label: "Cambiar fondo de pantalla", category: "system", risk: "low", icon: "preferences-desktop-wallpaper",
        fields: [
            { key: "file", label: "Imagen (ruta)", kind: "text", default: "" },
            { key: "target", label: "Destino", kind: "choice", default: "all",
              choices: [{ value: "all", text: "Todos" }, { value: "morning", text: "Mañana" }, { value: "afternoon", text: "Tarde" },
                        { value: "night", text: "Noche" }, { value: "light", text: "Tema claro" }, { value: "dark", text: "Tema oscuro" }] }
        ] },
    media: { label: "Control de medios", category: "system", risk: "low", icon: "media-playback-start",
        fields: [{ key: "cmd", label: "Acción", kind: "choice", default: "toggle",
                   choices: [{ value: "toggle", text: "Reproducir/Pausa" }, { value: "pause", text: "Pausar" },
                             { value: "next", text: "Siguiente" }, { value: "previous", text: "Anterior" }] }] },
    sound: { label: "Reproducir sonido del sistema", category: "system", risk: "low", icon: "audio-speakers",
        fields: [{ key: "event", label: "Evento (p. ej. notification, reminder)", kind: "text", default: "notification" }] },
    kdeText: { label: "Enviar texto a un dispositivo (KDE Connect)", category: "devices", risk: "medium", icon: "smartphone",
        fields: [
            { key: "device", label: "Dispositivo (vacío = el primero conectado)", kind: "text", default: "" },
            { key: "text", label: "Texto", kind: "text", default: "" }
        ] },
    power: { label: "Perfil de energía", category: "system", risk: "low", icon: "preferences-system-power",
        fields: [{ key: "profile", label: "Perfil", kind: "choice", default: "balanced",
                   choices: [{ value: "power-saver", text: "Ahorro" }, { value: "balanced", text: "Equilibrado" }, { value: "performance", text: "Rendimiento" }] }] },
    lock: { label: "Bloquear pantalla", category: "system", risk: "low", icon: "system-lock-screen", fields: [] },
    automation: { label: "Ejecutar otra automatización", category: "system", risk: "low", icon: "system-run",
        fields: [{ key: "name", label: "Nombre", kind: "text", default: "" }] },
    wait: { label: "Esperar", category: "system", risk: "low", icon: "chronometer",
        fields: [{ key: "seconds", label: "Segundos", kind: "number", default: 5, min: 0, max: 3600 }] },
    if: { label: "Si… (condicional)", category: "system", risk: "low", icon: "dialog-question",
        fields: [
            { key: "condKind", label: "Condición", kind: "choice", default: "onBattery", choices: COND_KINDS },
            { key: "condValue", label: "Valor", kind: "text", default: "", showIf: { key: "condKind", in: ["batteryBelow", "timeBetween", "weekday", "wifi", "mode", "appActive"] } },
            { key: "negate", label: "Invertir (si NO se cumple)", kind: "bool", default: false },
            { key: "then", label: "Acciones siguientes que dependen de la condición", kind: "number", default: 1, min: 0, max: 20 }
        ] }
};

var ORDER = ["openApp", "openUrl", "openFile", "panel", "snap", "notify", "volume", "brightness", "dnd", "mode", "theme", "profile",
    "wallpaper", "media", "sound", "power", "lock", "kdeText", "command", "automation", "wait", "if"];

var MAX_ACTIONS = 50;
var MAX_WAIT_SECONDS = 3600;

function types() { return ORDER.slice(); }
function spec(type) { return CATALOG[type] || null; }

function defaults(type) {
    var s = CATALOG[type];
    if (!s) return null;
    var out = { type: type };
    s.fields.forEach(function (f) { out[f.key] = f.default; });
    return out;
}

function fieldVisible(field, values) {
    if (!field.showIf) return true;
    var v = values[field.showIf.key];
    return field.showIf.in.indexOf(v) >= 0;
}

function categoryOf(action) { var s = CATALOG[action && action.type]; return s ? s.category : null; }
function riskOf(action) { var s = CATALOG[action && action.type]; return s ? s.risk : "danger"; }

function validHttpUrl(u) { return /^(https?:\/\/[^\s\/$.?#][^\s]*|mailto:[^\s@]+@[^\s@]+)$/i.test(u || ""); }
function validTime(t) { return /^([01]?\d|2[0-3]):[0-5]\d$/.test(t || ""); }

// null si es correcta; si no, mensaje de error en español.
function validate(action) {
    if (!action || typeof action !== "object") return "Acción no válida";
    var s = CATALOG[action.type];
    if (!s) return "Tipo de acción desconocido: " + action.type;
    var t = action.type;
    // Solo números o cadenas numéricas no vacías: "" y null no cuentan como 0.
    function num(k, lo, hi) {
        var v = action[k];
        if (typeof v === "string" ? v.trim() === "" : typeof v !== "number") return false;
        var n = Number(v); return isFinite(n) && n >= lo && n <= hi;
    }
    function str(k) { return typeof action[k] === "string" && action[k].trim() !== ""; }
    switch (t) {
    case "command":
        if (!str("cmd")) return "Falta el comando";
        if (!action.shell) {
            var argv = shellSplit(action.cmd);
            if (argv === null) return "Comillas sin cerrar en el comando";
            if (argv.length === 0 || argv[0] === "") return "El comando no tiene programa que ejecutar";
        }
        break;
    case "openApp": if (!str("app")) return "Falta la aplicación"; break;
    case "openUrl": if (!validHttpUrl(action.url)) return "La URL debe empezar por http://, https:// o mailto:"; break;
    case "openFile": if (!str("path")) return "Falta la ruta"; break;
    case "panel": if (!PANELS.some(function (p) { return p.value === action.name; })) return "Panel desconocido"; break;
    case "notify": if (!str("title") && !str("body")) return "La notificación necesita título o mensaje"; break;
    case "volume":
        if (["set", "up", "down", "mute", "unmute", "toggle"].indexOf(action.mode) < 0) return "Acción de volumen desconocida";
        if (["set", "up", "down"].indexOf(action.mode) >= 0 && !num("value", 0, 100)) return "El volumen va de 0 a 100";
        break;
    case "brightness":
        if (["set", "up", "down"].indexOf(action.mode) < 0) return "Acción de brillo desconocida";
        if (!num("value", 1, 100)) return "El brillo va de 1 a 100";
        break;
    case "dnd": if (["on", "off", "toggle"].indexOf(action.mode) < 0) return "Acción desconocida"; break;
    case "mode": if (["game", "presentation", "off"].indexOf(action.name) < 0) return "Modo desconocido"; break;
    case "theme": if (["dark", "light", "toggle"].indexOf(action.mode) < 0) return "Tema desconocido"; break;
    case "profile": if (!str("name")) return "Falta el nombre del perfil"; break;
    case "snap":
        if (SNAP_POSITIONS.indexOf(action.position) < 0 && !/^grid:\d+x\d+:\d+,\d+(:\d+,\d+)?$/.test(action.position || "")) return "Posición de Snap desconocida";
        break;
    case "wallpaper": if (!str("file")) return "Falta la imagen"; break;
    case "media": if (["toggle", "pause", "next", "previous"].indexOf(action.cmd) < 0) return "Acción de medios desconocida"; break;
    case "sound": if (!/^[a-z0-9_-]{1,40}$/i.test(action.event || "")) return "Nombre de evento no válido"; break;
    case "kdeText": if (!str("text")) return "Falta el texto"; break;
    case "power": if (["power-saver", "balanced", "performance"].indexOf(action.profile) < 0) return "Perfil de energía desconocido"; break;
    case "automation": if (!str("name")) return "Falta el nombre de la automatización"; break;
    case "wait": if (!num("seconds", 0, MAX_WAIT_SECONDS)) return "La espera va de 0 a " + MAX_WAIT_SECONDS + " segundos"; break;
    case "if":
        if (!COND_KINDS.some(function (c) { return c.value === action.condKind; })) return "Condición desconocida";
        if (!num("then", 0, 20)) return "El número de acciones afectadas va de 0 a 20";
        if (action.condKind === "batteryBelow" && !(Number(action.condValue) >= 1 && Number(action.condValue) <= 100)) return "El porcentaje va de 1 a 100";
        if (action.condKind === "timeBetween") {
            var parts = String(action.condValue || "").split("-");
            if (parts.length !== 2 || !validTime(parts[0].trim()) || !validTime(parts[1].trim())) return "Usa el formato 22:00-07:00";
        }
        if (action.condKind === "weekday" && !/^[1-7](\s*,\s*[1-7])*$/.test((action.condValue || "").trim())) return "Usa días del 1 al 7 separados por comas";
        if (["wifi", "mode", "appActive"].indexOf(action.condKind) >= 0 && !str("condValue")) return "Falta el valor de la condición";
        break;
    }
    return null;
}

// Valida una lista completa; devuelve [{ index, error }].
function validateList(actions) {
    var errs = [];
    if (!Array.isArray(actions)) return [{ index: -1, error: "La lista de acciones no es válida" }];
    if (actions.length > MAX_ACTIONS) errs.push({ index: -1, error: "Máximo " + MAX_ACTIONS + " acciones" });
    actions.forEach(function (a, i) { var e = validate(a); if (e) errs.push({ index: i, error: e }); });
    return errs;
}

// Divide un comando en argumentos sin shell: comillas simples y dobles, barra invertida.
// No expande variables, comodines ni ~ (eso lo hace expandHome). null si las comillas no cierran.
function shellSplit(str) {
    var out = [], cur = "", has = false, q = null;
    for (var i = 0; i < str.length; i++) {
        var c = str[i];
        if (q === "'") { if (c === "'") q = null; else cur += c; continue; }
        if (q === '"') {
            if (c === '"') q = null;
            else if (c === "\\" && i + 1 < str.length && '"\\'.indexOf(str[i + 1]) >= 0) cur += str[++i];
            else cur += c;
            continue;
        }
        if (c === "'" || c === '"') { q = c; has = true; continue; }
        if (c === "\\" && i + 1 < str.length) { cur += str[++i]; has = true; continue; }
        if (/\s/.test(c)) { if (cur !== "" || has) { out.push(cur); cur = ""; has = false; } continue; }
        cur += c; has = true;
    }
    if (q !== null) return null;
    if (cur !== "" || has) out.push(cur);
    return out;
}

function expandHome(p, home) {
    if (!home) return p;
    if (p === "~") return home;
    if (p.indexOf("~/") === 0) return home + p.slice(1);
    return p;
}

// ---- Condiciones ----
function weekdayList(s) { return String(s || "").split(",").map(function (x) { return parseInt(x, 10); }).filter(function (n) { return n >= 1 && n <= 7; }); }
function minutesOf(t) { var p = t.trim().split(":"); return parseInt(p[0], 10) * 60 + parseInt(p[1], 10); }

// ctx: { onBattery, batteryPct, hour, minute, weekday (1=lun..7=dom), dnd, mode, ssid, activeClass }
function evalCondition(a, ctx) {
    var r = false, v = (a.condValue || "").trim();
    switch (a.condKind) {
    case "onBattery": r = !!ctx.onBattery; break;
    case "batteryBelow": r = ctx.batteryPct >= 0 && ctx.batteryPct < Number(v); break;
    case "timeBetween": {
        var m = v.split("-");
        if (m.length !== 2 || !validTime(m[0].trim()) || !validTime(m[1].trim())) { r = false; break; }
        var from = minutesOf(m[0]), to = minutesOf(m[1]), now = ctx.hour * 60 + ctx.minute;
        r = from <= to ? (now >= from && now < to) : (now >= from || now < to);   // admite rangos que cruzan medianoche
        break;
    }
    case "weekday": r = weekdayList(v).indexOf(ctx.weekday) >= 0; break;
    case "wifi": r = !!ctx.ssid && ctx.ssid.toLowerCase() === v.toLowerCase(); break;
    case "dnd": r = !!ctx.dnd; break;
    case "mode": r = ctx.mode === v; break;
    case "appActive": r = !!ctx.activeClass && ctx.activeClass.toLowerCase() === v.toLowerCase(); break;
    default: r = false;
    }
    return a.negate ? !r : r;
}

// Índice de la siguiente acción tras un "if": si se cumple continúa; si no, salta las N siguientes.
function after(actions, i, ctx) {
    var a = actions[i];
    if (evalCondition(a, ctx)) return i + 1;
    return i + 1 + Math.max(0, Number(a.then) || 0);
}

// ---- Dispositivos ----
// Resuelve un dispositivo KDE Connect por id o nombre; vacío = el primero emparejado y alcanzable.
function pickDevice(devices, query) {
    var q = (query || "").trim().toLowerCase();
    var ok = (devices || []).filter(function (d) { return d.paired && d.reachable; });
    if (q === "") return ok.length > 0 ? ok[0] : null;
    var name = function (d) { return String(d.name || "").toLowerCase(); };
    var exact = ok.filter(function (d) { return d.id === query.trim() || name(d) === q; });
    if (exact.length) return exact[0];
    var part = ok.filter(function (d) { return name(d).indexOf(q) >= 0; });
    return part.length ? part[0] : null;
}

// ---- Descripciones ----
function describe(a) {
    var s = CATALOG[a && a.type];
    if (!s) return "Acción desconocida";
    switch (a.type) {
    case "command": return "Ejecutar: " + a.cmd;
    case "openApp": return "Abrir " + a.app;
    case "openUrl": return "Abrir " + a.url;
    case "openFile": return "Abrir " + a.path;
    case "panel": return "Mostrar " + ((PANELS.filter(function (p) { return p.value === a.name; })[0] || {}).text || a.name);
    case "notify": return "Notificar: " + (a.title || a.body);
    case "volume": return a.mode === "set" ? "Volumen al " + a.value + " %" : a.mode === "up" ? "Subir volumen " + a.value + " %"
        : a.mode === "down" ? "Bajar volumen " + a.value + " %" : a.mode === "mute" ? "Silenciar" : a.mode === "unmute" ? "Quitar silencio" : "Alternar silencio";
    case "brightness": return a.mode === "set" ? "Brillo al " + a.value + " %" : (a.mode === "up" ? "Subir" : "Bajar") + " brillo " + a.value + " %";
    case "dnd": return (a.mode === "on" ? "Activar" : a.mode === "off" ? "Desactivar" : "Alternar") + " No molestar";
    case "mode": return a.name === "off" ? "Salir del modo juego/presentación" : "Modo " + (a.name === "game" ? "juego" : "presentación");
    case "theme": return "Tema " + (a.mode === "dark" ? "oscuro" : a.mode === "light" ? "claro" : "(alternar)");
    case "profile": return "Perfil «" + a.name + "»";
    case "snap": return "Ventana: " + (SNAP_TEXT[a.position] || a.position);
    case "wallpaper": return "Fondo: " + a.file;
    case "media": return "Medios: " + a.cmd;
    case "sound": return "Sonido: " + a.event;
    case "kdeText": return "Enviar texto a " + (a.device || "el primer dispositivo");
    case "power": return "Energía: " + a.profile;
    case "lock": return "Bloquear pantalla";
    case "automation": return "Ejecutar «" + a.name + "»";
    case "wait": return "Esperar " + a.seconds + " s";
    case "if": return "Si " + (a.negate ? "NO " : "") + ((COND_KINDS.filter(function (c) { return c.value === a.condKind; })[0] || {}).text || a.condKind)
        + (a.condValue ? " " + a.condValue : "") + " → siguientes " + a.then;
    }
    return s.label;
}
