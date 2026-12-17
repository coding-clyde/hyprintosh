pragma Singleton

import Quickshell
import QtQuick

Singleton {
    readonly property bool dark: Settings.options.darkMode

    // Transparencia del cristal (Ajustes > Apariencia): escala la opacidad base de cada tono.
    readonly property real glassKeep: 1 - Settings.options.glassTransparency
    // Reducir transparencia (Accesibilidad) hace opaco el cristal; alto contraste marca más los bordes.
    readonly property color glass: Qt.alpha(dark ? "#1e1e22" : "#f6f6f8",
        Settings.options.reduceTransparency ? 1 : (dark ? 0.65 : 0.72) * glassKeep)
    readonly property color glassBorder: Settings.options.highContrast
        ? (dark ? "#80ffffff" : "#99000000") : (dark ? "#26ffffff" : "#1f000000")
    readonly property color highlight: dark ? "#1fffffff" : "#80ffffff"
    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color textSecondary: dark ? "#a1a1a6" : "#6e6e73"
    readonly property color windowBg: dark ? "#1e1e20" : "#f2f2f7"
    readonly property color sidebarBg: dark ? "#2a2a2d" : "#e4e4ea"
    readonly property color card: dark ? "#2c2c2f" : "#ffffff"
    // Liquid Glass de ventanas: la ventana es transparente y el cristal lo pone hyprglass;
    // las zonas de contenido pintan su propio fondo opaco (windowBg) y las barras laterales quedan translúcidas.
    readonly property bool liquid: Settings.options.liquidGlass && !Settings.options.reduceTransparency
    readonly property color windowColor: liquid ? "transparent" : windowBg
    readonly property color sidebarColor: liquid ? Qt.alpha(dark ? "#202026" : "#f2f2f7", (dark ? 0.30 : 0.40) * glassKeep) : sidebarBg
    // Colores de acento de Ajustes > Apariencia (tono oscuro y claro) y su nombre para GNOME/GTK.
    readonly property var accentPalette: ({
        blue:     { dark: "#0a84ff", light: "#007aff", gtk: "blue" },
        purple:   { dark: "#bf5af2", light: "#af52de", gtk: "purple" },
        pink:     { dark: "#ff375f", light: "#ff2d55", gtk: "pink" },
        red:      { dark: "#ff453a", light: "#ff3b30", gtk: "red" },
        orange:   { dark: "#ff9f0a", light: "#ff9500", gtk: "orange" },
        yellow:   { dark: "#ffd60a", light: "#ffcc00", gtk: "yellow" },
        green:    { dark: "#30d158", light: "#34c759", gtk: "green" },
        graphite: { dark: "#98989d", light: "#8e8e93", gtk: "slate" }
    })
    readonly property var accentChoice: accentPalette[Settings.options.accentName] ?? accentPalette.blue
    readonly property color accent: dark ? accentChoice.dark : accentChoice.light

    // Aplica el acento a las apps GTK si gsettings lo soporta (GNOME 47 o superior).
    function setAccent(name) {
        Settings.options.accentName = accentPalette[name] ? name : "blue";
        Quickshell.execDetached(["sh", "-c",
            "command -v gsettings >/dev/null && gsettings set org.gnome.desktop.interface accent-color '" + accentChoice.gtk + "' 2>/dev/null || true"]);
    }

    readonly property var fontFamilies: [Settings.options.fontFamily, "SF Pro Text", "Inter", "Noto Sans"]
    // Qt/QML solo acepta un nombre en font.family; fontconfig aplica la sustitución si falta.
    readonly property string fontFamily: Settings.options.fontFamily || "Inter"
    readonly property int fontSize: 13
    readonly property int radius: 14
    readonly property int spacing: 14
    readonly property int animationMs: Settings.options.reduceMotion ? 0 : 220

    // Cambia el modo y avisa a las aplicaciones GTK y al portal (si hay gsettings).
    function setDark(value) {
        Settings.options.darkMode = value;
        // hyprglass (si está cargado) cambia de tema de cristal en vivo.
        Quickshell.execDetached(["hyprctl", "eval",
            "if hl.plugin.hyprglass then hl.plugin.hyprglass.config({ default_theme = \"" + (value ? "dark" : "light") + "\" }) end"]);
        Quickshell.execDetached(["sh", "-c",
            "command -v gsettings >/dev/null && gsettings set org.gnome.desktop.interface color-scheme \"$1\"",
            "sh", value ? "prefer-dark" : "prefer-light"]);
    }
}
