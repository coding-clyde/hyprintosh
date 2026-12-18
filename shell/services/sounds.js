.pragma library

// Sonidos del sistema: evento -> archivo del tema freedesktop, elección de reproductor,
// construcción de la orden (argv, sin shell) y anti-solapado. Lógica pura: probada con node
// en tests/sounds.test.mjs.

// Nombres según el estándar de nombres de sonidos de freedesktop (paquete sound-theme-freedesktop).
const EVENTS = {
    "login":        { file: "desktop-login.oga",       label: "Inicio de sesión",        priority: false },
    "notification": { file: "message-new-instant.oga", label: "Notificación",            priority: false },
    "volume":       { file: "audio-volume-change.oga", label: "Cambio de volumen",       priority: false },
    "screenshot":   { file: "camera-shutter.oga",      label: "Captura de pantalla",     priority: false },
    "trash":        { file: "trash-empty.oga",         label: "Papelera",                priority: false },
    "error":        { file: "dialog-error.oga",        label: "Error",                   priority: true },
    "reminder":     { file: "alarm-clock-elapsed.oga", label: "Recordatorio",            priority: false },
    "device":       { file: "device-added.oga",        label: "Dispositivo conectado",   priority: false },
    "battery-low":  { file: "battery-low.oga",         label: "Batería baja",            priority: true },
    // El tema no trae sonido de bloqueo: se usa el de cierre de servicio.
    "lock":         { file: "service-logout.oga",      label: "Bloqueo de sesión",       priority: false }
};

const PLAYERS = ["pw-play", "paplay", "ffplay"];   // por orden de preferencia
const MIN_GAP_MS = 300;                             // mismo evento: no repetir antes de esto

function eventNames() {
    return Object.keys(EVENTS);
}

// Devuelve el nombre canónico del evento o null si no existe (acepta mayúsculas y espacios).
function parseEvent(text) {
    const name = String(text === undefined || text === null ? "" : text).trim().toLowerCase();
    return Object.prototype.hasOwnProperty.call(EVENTS, name) ? name : null;
}

// Eventos que suenan aunque haya "No molestar" (y que pueden interrumpir a otro sonido).
function breaksDnd(name) {
    return !!(EVENTS[name] && EVENTS[name].priority);
}

// Rutas candidatas del archivo en cada carpeta del tema (la primera que exista gana; eso lo comprueba QML).
function soundCandidates(name, dirs) {
    const ev = EVENTS[name];
    if (!ev) return [];
    return dirs.map(d => d.replace(/\/+$/, "") + "/" + ev.file);
}

// available: { "pw-play": true, "paplay": false, ... } -> nombre del reproductor preferido o null.
function choosePlayer(available) {
    for (const p of PLAYERS)
        if (available && available[p] === true) return p;
    return null;
}

// Orden para reproducir un archivo. volume en 0..1. Devuelve argv (nunca pasa por un shell).
function playCommand(player, file, volume) {
    const v = Math.min(1, Math.max(0, Number(volume) || 0));
    if (player === "pw-play")
        return ["pw-play", "--volume=" + v.toFixed(2), file];
    if (player === "paplay")
        return ["paplay", "--volume=" + Math.round(v * 65536), file];
    if (player === "ffplay")
        return ["ffplay", "-nodisp", "-autoexit", "-loglevel", "error", "-volume", String(Math.round(v * 100)), file];
    throw new Error("reproductor desconocido: " + player);
}

// Decide si un sonido suena ahora.
//   state: { lastAt: { evento: milisegundos } }   (se modifica con record)
//   busy: ya hay un sonido sonando o resolviéndose
//   urgent: prioritario (error, batería) o lanzado a mano desde Ajustes
// Devuelve { action: "play" | "preempt" | "drop", reason }.
function admit(state, name, now, busy, urgent) {
    if (!EVENTS[name]) return { action: "drop", reason: "evento desconocido" };
    const last = state.lastAt[name];
    if (last !== undefined && now - last < MIN_GAP_MS)
        return { action: "drop", reason: "repetido" };
    if (busy) {
        if (urgent) return { action: "preempt", reason: "interrumpe al sonido en curso" };
        return { action: "drop", reason: "ya suena otro sonido" };
    }
    return { action: "play", reason: "" };
}

function record(state, name, now) {
    state.lastAt[name] = now;
    return state;
}

function newState() {
    return { lastAt: {} };
}

// Busca el archivo en las carpetas del tema. Nombre y carpetas llegan como parámetros posicionales (no van dentro del script).
const FIND_SCRIPT = 'name="$1"; shift; for d in "$@"; do if [ -f "$d/$name" ]; then printf "%s" "$d/$name"; exit 0; fi; done; exit 1';
