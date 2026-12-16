pragma Singleton

import Quickshell
import QtQuick

Singleton {
    readonly property bool dark: Settings.options.darkMode

    readonly property color glass: dark ? "#a61e1e22" : "#b8f6f6f8"
    readonly property color glassBorder: dark ? "#26ffffff" : "#1f000000"
    readonly property color highlight: dark ? "#1fffffff" : "#80ffffff"
    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color textSecondary: dark ? "#a1a1a6" : "#6e6e73"
    readonly property color windowBg: dark ? "#1e1e20" : "#f2f2f7"
    readonly property color sidebarBg: dark ? "#2a2a2d" : "#e4e4ea"
    readonly property color card: dark ? "#2c2c2f" : "#ffffff"
    // Liquid Glass de ventanas: la ventana es transparente y el cristal lo pone hyprglass;
    // las zonas de contenido pintan su propio fondo opaco (windowBg) y las barras laterales quedan translúcidas.
    readonly property bool liquid: Settings.options.liquidGlass
    readonly property color windowColor: liquid ? "transparent" : windowBg
    readonly property color sidebarColor: liquid ? (dark ? "#4d202026" : "#66f2f2f7") : sidebarBg
    readonly property color accent: dark ? "#0a84ff" : "#007aff"

    readonly property var fontFamilies: [Settings.options.fontFamily, "SF Pro Text", "Inter", "Noto Sans"]
    // Qt/QML solo acepta un nombre en font.family; fontconfig aplica la sustitución si falta.
    readonly property string fontFamily: Settings.options.fontFamily || "Inter"
    readonly property int fontSize: 13
    readonly property int radius: 14
    readonly property int spacing: 14
    readonly property int animationMs: 220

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
