pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import "wallpapers.js" as W

// Fondo de pantalla: por monitor, por hora del día, sincronizado con el tema claro/oscuro y, si hay
// mpvpaper, animado (se detiene con batería para ahorrar energía).
Singleton {
    id: root

    property int hour: new Date().getHours()
    readonly property string slot: W.slotFor(hour)
    readonly property bool animated: Settings.options.wallpaperVideoOn && Settings.options.wallpaperVideo !== ""
        && System.tools["mpvpaper"] === true && (Settings.options.wallpaperVideoOnBattery || !UPower.onBattery)

    function pathFor(screenName) {
        return W.pick(Settings.options, screenName, hour, Theme.dark);
    }

    // Asigna un archivo a un destino: "all", "monitor:<nombre>", "morning", "afternoon", "night", "light", "dark".
    function assign(target, file) {
        if (target === "all") { Settings.options.wallpaper = file; return; }
        const t = Object.assign({}, Settings.options.wallpaperTargets);
        t[target] = file;
        Settings.options.wallpaperTargets = t;
    }
    function clear(target) {
        if (target === "all") { Settings.options.wallpaper = ""; return; }
        const t = Object.assign({}, Settings.options.wallpaperTargets);
        delete t[target];
        Settings.options.wallpaperTargets = t;
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            const h = new Date().getHours();
            if (h !== root.hour) {
                root.hour = h;
                if (Settings.options.autoThemeByTime) Theme.setDark(W.darkAt(h));
            }
        }
    }

    Component.onCompleted: if (Settings.options.autoThemeByTime) Theme.setDark(W.darkAt(hour))

    // Fondo animado: mpvpaper dura lo que dura el proceso.
    Process {
        running: root.animated
        command: ["mpvpaper", "-o", "no-audio loop hwdec=auto", "ALL", Settings.options.wallpaperVideo]
    }
}
