pragma Singleton

import Quickshell
import QtQuick

Singleton {
    readonly property bool dark: Settings.options.darkMode

    // Transparencia del cristal (Ajustes > Apariencia): escala la opacidad base de cada tono.
    readonly property real glassKeep: 1 - Settings.options.glassTransparency
    // Reducir transparencia (Accesibilidad) hace opaco el cristal; alto contraste marca más los bordes.
    // Panel de cristal = material «Thick» del kit.
    // Base clara o azulada muy translúcida: el color sale del fondo desenfocado que hay detrás.
    readonly property color glass: Settings.options.reduceTransparency ? (dark ? "#2b2b31" : "#f2f2f2")
        : Qt.alpha(dark ? "#262630" : "#f6f6f6", Math.min(1, (dark ? 0.62 : 0.68) * glassKeep))
    // El canto ya lo dibuja GlassRim: el trazo plano solo queda con alto contraste o sin transparencia.
    readonly property int glassBorderWidth: Settings.options.highContrast || Settings.options.reduceTransparency ? 1 : 0
    readonly property color glassBorder: Settings.options.highContrast
        ? (dark ? "#80ffffff" : "#99000000") : (dark ? "#26ffffff" : "#1f000000")
    readonly property color highlight: dark ? "#1fffffff" : "#80ffffff"
    // Menús y barras laterales van más esmerilados que el resto del cristal: se leen sobre cualquier fondo.
    function frosted(darkHex, lightHex) {
        return Qt.alpha(dark ? darkHex : lightHex, Settings.options.reduceTransparency ? 1 : Math.min(1, 0.80 * glassKeep));
    }
    readonly property color menuFill: frosted("#2e2e31", "#f5f5f5")

    // ── Tokens del UI Kit «macOS 27 (Community)» de Figma (páginas Materials, Windows y Examples) ──
    // Materiales: relleno + desenfoque de fondo de 60 px (el desenfoque lo pone el compositor).
    // Claro: #f6f6f6 al 72/60/48/36 % (Ultra Thick #ececec al 88 %). Oscuro: negro al 50/40/29/20/10 %.
    readonly property int materialBlur: 60
    function material(lightHex, lightAlpha, darkAlpha) {
        return Qt.alpha(dark ? "#000000" : lightHex,
            Settings.options.reduceTransparency ? 1 : Math.min(1, (dark ? darkAlpha : lightAlpha) * glassKeep));
    }
    readonly property color matUltraThick: material("#ececec", 0.88, 0.50)
    readonly property color matThick: material("#f6f6f6", 0.72, 0.40)
    readonly property color matMedium: material("#f6f6f6", 0.60, 0.29)
    readonly property color matThin: material("#f6f6f6", 0.48, 0.20)
    readonly property color matUltraThin: material("#f6f6f6", 0.36, 0.10)

    // Radios del kit: ventana y diálogo 16, panel de utilidades 15, alerta 10, Liquid Glass grande 34, cápsula.
    readonly property int radiusWindow: 16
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

    // ── Resto de radios y medidas del kit (Figma: Dock, Barra de menús, Barras laterales, Barras de herramientas) ──
    readonly property int radiusDock: 15          // relleno del Dock (el marco exterior de la variante clara marca 100; se usa 15)
    readonly property int radiusUtilityPanel: 15
    readonly property int radiusAlert: 10
    readonly property int radiusGlassLarge: 34    // Liquid Glass grande y mediano
    readonly property int radiusCapsule: 100      // botones, segmentos, búsqueda
    readonly property int radiusMenuBarItem: 4
    readonly property int radiusStoplight: 7      // círculos de 14 px
    readonly property int sidebarWidth: 240
    readonly property int sidebarTop: 52          // zona de los semáforos
    readonly property int sidebarRowLarge: 36     // radio 8
    readonly property int sidebarRowMedium: 32    // radio 5
    readonly property int sidebarRowSmall: 24     // radio 5
    readonly property int menuBarItemHeight: 24
    readonly property int controlMedium: 24       // cápsulas de la barra de herramientas
    readonly property int controlXL: 36
    // Dock: medidas con el icono a 36 px; Dock.qml las escala con el tamaño de icono elegido en Ajustes.
    readonly property int dockKitIcon: 36
    readonly property real dockKitPad: 8
    readonly property real dockKitPadWall: 11     // lado pegado al borde: deja sitio al punto de «app abierta» (alto total 55)
    readonly property real dockKitGap: 9

    // Los modos de fusión del kit (LUMINOSITY, LINEAR_DODGE, LINEAR_BURN, MULTIPLY) no existen en QML:
    // cada pila de capas se sustituye por un color plano equivalente calculado con alfa normal. Son aproximaciones propias, no valores de Figma.
    // Dock: capas #4d4d4d/#454545 LUMINOSITY + #1a1a1a 10 % LINEAR_BURN + blanco 8 % LIGHTEN.
    readonly property color dockFill: Settings.options.reduceTransparency ? (dark ? "#3a3a3a" : "#d4d4d4")
        : (dark ? Qt.alpha("#545454", 0.59 * glassKeep) : Qt.alpha("#606060", 0.42 * glassKeep))
    readonly property color dockEdge: "#40000000"            // trazo exterior de 0,5 px, negro al 25 %
    readonly property color dockInnerGlow: "#17ffffff"       // inner shadows de 16 px (#161616 LINEAR_DODGE) ≈ blanco al 9 %
    readonly property color dockSpecular: "#80ffffff"        // línea fina de los cantos (#808080 LINEAR_DODGE, 1,5 px)
    readonly property color dockDot: "#707070"
    // Barra de menús.
    readonly property color menuBarLabel: dark ? "#ffffff" : "#d9000000"
    readonly property color menuBarSelection: dark ? "#14ffffff" : "#14000000"
    // Barra lateral: selección (activa e inactiva) y símbolo de la barra de herramientas.
    readonly property color sidebarSelection: dark ? "#17ffffff" : "#12000000"
    readonly property color sidebarSelectionInactive: dark ? "#0dffffff" : "#0a000000"
    readonly property color toolbarSymbol: dark ? "#ffffff" : "#1a1a1a"
    readonly property color toolbarSymbolDisabled: dark ? "#404040" : "#4d1a1a1a"   // oscuro: del kit; claro: mismo símbolo al 30 %, propio
    // Cápsula de la barra de herramientas: #fbfbfb (claro) / #0d0d0d (oscuro) con MULTIPLY en el kit. Aquí, color plano; el borde es aproximado.
    readonly property color capsuleFill: dark ? "#14ffffff" : "#99ffffff"
    readonly property color capsuleEdge: dark ? "#14ffffff" : "#14000000"
    readonly property color capsuleActive: dark ? "#33ffffff" : "#14000000"
    // Semáforos de 14 px: relleno clásico y brillo interior con los tonos que da el kit (cerrar #fa9891, minimizar #ffda66, zoom #ade392).
    readonly property color stoplightClose: "#ff5f57"
    readonly property color stoplightMinimize: "#febc2e"
    readonly property color stoplightZoom: "#28c840"
    readonly property color stoplightInactive: dark ? "#55ffffff" : "#33000000"

    // Física de muelle (SpringAnimation de Qt): rigidez, amortiguación y masa. Menos damping = más rebote.
    readonly property real springStiffness: 4.2
    readonly property real springDamping: 0.26
    readonly property real springMass: 1
    // Tiempo tras el que un muelle ya se ha asentado (para controles que siguen el fondo cuadro a cuadro).
    readonly property int springSettleMs: Settings.options.reduceMotion ? 80 : 650
    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color textSecondary: dark ? "#a1a1a6" : "#6e6e73"
    readonly property color windowBg: dark ? "#1e1e1e" : "#ffffff"
    readonly property color sidebarBg: dark ? "#161616" : "#e6e6e6"
    readonly property color card: dark ? "#252525" : "#f7f7f7"
    readonly property color cardSeparator: dark ? "#303030" : "#ebebeb"
    // Listas: fila alterna y fila seleccionada.
    readonly property color rowAlt: dark ? "#292929" : "#f2f2f2"
    readonly property color selectionFill: Settings.options.accentName === "blue"
        ? (dark ? "#0158d2" : "#0165e2") : Qt.darker(accent, 1.2)
    // Liquid Glass de ventanas: la ventana es transparente y el cristal lo pone hyprglass;
    // las zonas de contenido pintan su propio fondo opaco (windowBg) y las barras laterales quedan translúcidas.
    readonly property bool liquid: Settings.options.liquidGlass && !Settings.options.reduceTransparency
    readonly property color windowColor: liquid ? "transparent" : windowBg
    readonly property color sidebarColor: liquid ? frosted("#222226", "#ececee") : sidebarBg
    // Colores de acento de Ajustes > Apariencia (tono oscuro y claro) y su nombre para GNOME/GTK.
    readonly property var accentPalette: ({
        blue:     { dark: "#0091ff", light: "#0088ff", gtk: "blue" },
        purple:   { dark: "#db34f2", light: "#cb30e0", gtk: "purple" },
        pink:     { dark: "#ff375f", light: "#ff2d55", gtk: "pink" },
        red:      { dark: "#ff4245", light: "#ff383c", gtk: "red" },
        orange:   { dark: "#ff9230", light: "#ff8d28", gtk: "orange" },
        yellow:   { dark: "#ffd600", light: "#ffcc00", gtk: "yellow" },
        green:    { dark: "#30d158", light: "#34c759", gtk: "green" },
        graphite: { dark: "#98989f", light: "#8e8e93", gtk: "slate" }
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
