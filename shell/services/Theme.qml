pragma Singleton

import Quickshell
import QtQuick

Singleton {
    readonly property bool dark: Settings.options.darkMode

    // Transparencia del cristal (Ajustes > Apariencia): escala la opacidad base de cada tono.
    readonly property real glassKeep: 1 - Settings.options.glassTransparency
    // Reducir transparencia (Accesibilidad) hace opaco el cristal; alto contraste marca más los bordes.
    // Panel de cristal = material «Thick» del kit.
    readonly property color glass: material("#f6f6f6", 0.72, 0.40)
    readonly property color glassBorder: Settings.options.highContrast
        ? (dark ? "#80ffffff" : "#99000000") : (dark ? "#26ffffff" : "#1f000000")
    readonly property color highlight: dark ? "#1fffffff" : "#80ffffff"

    // ── Tokens del UI Kit «macOS 27 (Community)» de Figma (páginas Materials, Windows y Examples) ──
    // Materiales: relleno + desenfoque de fondo de 60 px (el desenfoque lo pone el compositor).
    // Claro: #f6f6f6 al 72/60/48/36 % (Ultra Thick #ececec al 88 %). Oscuro: negro al 50/40/29/20/10 %.
    readonly property int materialBlur: 60
    function material(lightHex, lightAlpha, darkAlpha) {
        return Qt.alpha(dark ? "#000000" : lightHex,
            Settings.options.reduceTransparency ? 1 : (dark ? darkAlpha : lightAlpha) * glassKeep);
    }
    readonly property color matUltraThick: material("#ececec", 0.88, 0.50)
    readonly property color matThick: material("#f6f6f6", 0.72, 0.40)
    readonly property color matMedium: material("#f6f6f6", 0.60, 0.29)
    readonly property color matThin: material("#f6f6f6", 0.48, 0.20)
    readonly property color matUltraThin: material("#f6f6f6", 0.36, 0.10)

    // Radios del kit: ventana y diálogo 16, panel de utilidades 15, alerta 10, Liquid Glass grande 34, cápsula.
    readonly property int radiusWindow: 16
    readonly property int radiusPanel: 24
    readonly property int radiusGroup: 12
    readonly property int radiusField: 8

    // Relleno de controles sobre una tarjeta (botones, segmentos, campos) y separadores.
    readonly property color controlFill: dark ? "#26ffffff" : "#0f000000"
    readonly property color controlFillHover: dark ? "#3dffffff" : "#1a000000"
    readonly property color separator: dark ? "#24ffffff" : "#1f3c3c43"
    // Borde de la ventana: el kit usa un trazo interior blanco al 20 % en oscuro.
    readonly property color windowStroke: dark ? "#33ffffff" : "#1f000000"
    // Reflejo especular del borde: luz fuerte en la esquina superior izquierda, reflejo débil en la opuesta.
    readonly property color rimBright: dark ? "#8cffffff" : "#e6ffffff"
    readonly property color rimDim: dark ? "#14ffffff" : "#33ffffff"
    readonly property color rimFar: dark ? "#47ffffff" : "#99ffffff"
    // Brillo interior arriba y abajo (los dos «inner shadow» LINEAR_DODGE del cristal del kit).
    readonly property color innerGlow: dark ? "#1affffff" : "#59ffffff"
    // Sombras suaves de las tarjetas interiores (la sombra de la ventana la pone Hyprland).
    readonly property color cardShadow: dark ? "#59000000" : "#14000000"

    // Física de muelle (SpringAnimation de Qt): rigidez, amortiguación y masa. Menos damping = más rebote.
    readonly property real springStiffness: 4.2
    readonly property real springDamping: 0.26
    readonly property real springMass: 1
    // Tiempo tras el que un muelle ya se ha asentado (para controles que siguen el fondo cuadro a cuadro).
    readonly property int springSettleMs: Settings.options.reduceMotion ? 80 : 650
    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color textSecondary: dark ? "#a1a1a6" : "#6e6e73"
    readonly property color windowBg: dark ? "#1e1e20" : "#f2f2f7"
    readonly property color sidebarBg: dark ? "#2a2a2d" : "#e4e4ea"
    readonly property color card: dark ? "#2c2c2f" : "#ffffff"
    // Liquid Glass de ventanas: la ventana es transparente y el cristal lo pone hyprglass;
    // las zonas de contenido pintan su propio fondo opaco (windowBg) y las barras laterales quedan translúcidas.
    readonly property bool liquid: Settings.options.liquidGlass && !Settings.options.reduceTransparency
    readonly property color windowColor: liquid ? "transparent" : windowBg
    readonly property color sidebarColor: liquid ? matMedium : sidebarBg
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
