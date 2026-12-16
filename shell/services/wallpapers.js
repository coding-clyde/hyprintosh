.pragma library

// Franja del día: morning 6-12, afternoon 12-20, night resto.
function slotFor(hour) {
    if (hour >= 6 && hour < 12) return "morning";
    if (hour >= 12 && hour < 20) return "afternoon";
    return "night";
}

// Prioridad: monitor concreto > horario > tema claro/oscuro > fondo general.
function pick(o, screenName, hour, dark) {
    const t = o.wallpaperTargets || {};
    if (t["monitor:" + screenName]) return t["monitor:" + screenName];
    if (o.wallpaperSchedule && t[slotFor(hour)]) return t[slotFor(hour)];
    if (o.wallpaperSyncTheme && t[dark ? "dark" : "light"]) return t[dark ? "dark" : "light"];
    return o.wallpaper || "";
}

// Tema automático: oscuro de 20:00 a 07:00.
function darkAt(hour) { return hour >= 20 || hour < 7 }
