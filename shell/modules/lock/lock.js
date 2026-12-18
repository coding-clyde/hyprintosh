.pragma library

// Lógica pura del bloqueo de pantalla: contador de fallos y espera creciente tras varios intentos.
// Sin estado global: cada función recibe el estado y devuelve uno nuevo.

var MAX_FAILS = 5;
var BASE_WAIT_MS = 30000;
var MAX_WAIT_MS = 900000;

function newState() {
    return { fails: 0, lockedUntil: 0 };
}

// Espera tras el fallo número `fails`: 0 hasta MAX_FAILS; después 30 s, 60 s, 120 s... hasta 15 min.
function waitFor(fails) {
    if (fails < MAX_FAILS)
        return 0;
    return Math.min(BASE_WAIT_MS * Math.pow(2, fails - MAX_FAILS), MAX_WAIT_MS);
}

// Registra un intento fallido en el instante `now` (ms).
function onFail(state, now) {
    const fails = state.fails + 1;
    const wait = waitFor(fails);
    return { fails: fails, lockedUntil: wait > 0 ? now + wait : state.lockedUntil };
}

// Un acierto borra el contador.
function onSuccess() {
    return newState();
}

function remainingMs(state, now) {
    return Math.max(0, state.lockedUntil - now);
}

function isLocked(state, now) {
    return remainingMs(state, now) > 0;
}

// Texto para la interfaz (español). Vacío si no hay nada que decir.
function message(state, now) {
    const left = remainingMs(state, now);
    if (left > 0)
        return "Demasiados intentos. Espera " + Math.ceil(left / 1000) + " s.";
    if (state.fails > 0)
        return "Contraseña incorrecta.";
    return "";
}

// Pequeño resumen para pruebas y registro.
function describe(state, now) {
    return { fails: state.fails, locked: isLocked(state, now), remainingMs: remainingMs(state, now) };
}
