.pragma library

// Perfiles de escritorio: instantánea de los ajustes que definen el aspecto y la disposición.
var KEYS = ["darkMode", "liquidGlass", "wallpaper", "wallpaperMode", "wallpaperFolder", "wallpaperTargets",
    "wallpaperSchedule", "wallpaperSyncTheme", "autoThemeByTime", "wallpaperVideo", "wallpaperVideoOn",
    "desktopIcons", "desktopIconSize", "desktopSort", "dockSize", "dockZoom", "dockPosition", "dockAutoHide",
    "dockPinned", "widgetsOn", "widgetPositions", "stageManager", "fontFamily", "barHeight", "clockFormat", "nightLightTemp"];

function clone(v) { return v === undefined ? undefined : JSON.parse(JSON.stringify(v)); }

function snapshot(options) {
    const out = {};
    for (const k of KEYS)
        if (options[k] !== undefined) out[k] = clone(options[k]);
    return out;
}

// Devuelve solo las claves conocidas del perfil (ignora lo que no esté en KEYS: un perfil editado a mano no puede tocar otros ajustes).
function sanitize(profile) {
    const out = {};
    if (!profile || typeof profile !== "object") return out;
    for (const k of KEYS)
        if (profile[k] !== undefined) out[k] = clone(profile[k]);
    return out;
}

function validName(name) { return typeof name === "string" && /^[^\s\/\\][^\/\\]{0,39}$/.test(name.trim()) && name.trim() !== ""; }
