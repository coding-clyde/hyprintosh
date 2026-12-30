import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import qs.components
import qs.services

PanelWindow {
    id: bar
    property var modelData
    screen: modelData

    WlrLayershell.namespace: "hyprintosh-bar"
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Settings.options.barHeight
    color: "transparent"

    // Datos de la ventana enfocada. Una recién abierta aún no los trae: hasta entonces se quedan los anteriores.
    property var activeWindow: null
    readonly property var latest: Windows.active?.lastIpcObject
    onLatestChanged: {
        if (!Windows.active) activeWindow = null;
        else if (latest?.class !== undefined) activeWindow = latest;
    }
    readonly property string activeClass: (activeWindow?.class ?? "").toLowerCase()
    readonly property var shellWindow: Windows.shellIdentity(activeWindow ?? {})

    // Nombre de la aplicación activa, como aparece junto al logo.
    readonly property string appName: {
        if (!activeWindow) return "Escritorio";
        if (shellWindow) return shellWindow.name;
        const e = DesktopEntries.heuristicLookup(activeWindow.class);
        if (e && e.name) return e.name;
        return activeWindow.class.charAt(0).toUpperCase() + activeWindow.class.slice(1);
    }

    readonly property bool isEditor: ["code", "code-oss", "codium", "cursor", "sublime_text", "gedit", "kate", "org.gnome.texteditor", "notas", "notes"]
        .includes(activeClass) || shellWindow?.name === "Notas"
    readonly property bool isBrowser: ["firefox", "zen", "zen-browser", "chromium", "google-chrome", "brave-browser", "librewolf", "vivaldi", "floorp", "org.mozilla.firefox", "microsoft-edge"]
        .includes(activeClass)

    function shortcut(mods, key) {
        return { dispatch: "sendshortcut " + mods + ", " + key + ", activewindow" };
    }

    // Menús de la aplicación activa. Archivo solo en editores; en navegadores, acciones de pestañas.
    readonly property var appMenu: {
        const out = [];
        const sc = (mods, key) => bar.shortcut(mods, key).dispatch;
        if (bar.isEditor) {
            out.push({ text: "Archivo", submenu: [
                { text: "Nuevo", hint: "Ctrl+N", dispatch: sc("CTRL", "N") },
                { text: "Abrir…", hint: "Ctrl+O", dispatch: sc("CTRL", "O") },
                { text: "Guardar", hint: "Ctrl+S", dispatch: sc("CTRL", "S") },
                { text: "Guardar como…", hint: "Ctrl+Shift+S", dispatch: sc("CTRL SHIFT", "S") },
                { separator: true },
                { text: "Cerrar ventana", dispatch: "killactive" }
            ] });
        }
        if (bar.isBrowser) {
            out.push({ text: "Pestañas", submenu: [
                { text: "Nueva pestaña", hint: "Ctrl+T", dispatch: sc("CTRL", "T") },
                { text: "Nueva ventana", hint: "Ctrl+N", dispatch: sc("CTRL", "N") },
                { text: "Cerrar pestaña", hint: "Ctrl+W", dispatch: sc("CTRL", "W") },
                { separator: true },
                { text: "Recargar", hint: "Ctrl+R", dispatch: sc("CTRL", "R") },
                { text: "Historial", hint: "Ctrl+H", dispatch: sc("CTRL", "H") },
                { text: "Descargas", hint: "Ctrl+J", dispatch: sc("CTRL", "J") },
                { text: "Buscar en la página", hint: "Ctrl+F", dispatch: sc("CTRL", "F") }
            ] });
        }
        out.push({ text: "Edición", submenu: [
            { text: "Deshacer", hint: "Ctrl+Z", dispatch: sc("CTRL", "Z") },
            { text: "Rehacer", hint: "Ctrl+Shift+Z", dispatch: sc("CTRL SHIFT", "Z") },
            { separator: true },
            { text: "Cortar", hint: "Ctrl+X", dispatch: sc("CTRL", "X") },
            { text: "Copiar", hint: "Ctrl+C", dispatch: sc("CTRL", "C") },
            { text: "Pegar", hint: "Ctrl+V", dispatch: sc("CTRL", "V") },
            { text: "Seleccionar todo", hint: "Ctrl+A", dispatch: sc("CTRL", "A") },
            { separator: true },
            { text: "Buscar…", hint: "Ctrl+F", dispatch: sc("CTRL", "F") }
        ] });
        out.push({ text: "Visualización", submenu: [
            { text: "Pantalla completa", dispatch: "fullscreen 0" },
            { text: "Monocle", dispatch: "fullscreen 1" },
            { separator: true },
            { text: "Alternar flotante", dispatch: "togglefloating" }
        ] });
        out.push({ text: "Ventana", submenu: [
            { text: "Minimizar", dispatch: "movetoworkspacesilent special:minimized" },
            { text: "Alternar flotante", dispatch: "togglefloating" },
            { text: "Alternar división", dispatch: "layoutmsg togglesplit" }
        ] });
        out.push({ text: "Ayuda", submenu: [
            { text: "Documentación de Hyprland", command: ["xdg-open", "https://wiki.hypr.land"] }
        ] });
        return out;
    }

    SystemClock {
        id: clock
        precision: Settings.options.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // En español como el resto de la interfaz (Qt.formatDateTime pone los nombres en inglés), y con los
    // segundos junto a los minutos: añadidos al final quedaban detrás del «p. m.».
    readonly property string clockText: {
        let format = Settings.options.clockFormat;
        if (Settings.options.clockSeconds && !format.includes("ss"))
            format = format.replace("mm", "mm:ss");
        return clock.date.toLocaleString(Qt.locale("es_ES"), format);
    }

    // Abre o cierra el menú del sistema (atajo de teclado / hyprintosh-msg).
    Connections {
        target: Panels
        function onSystemMenuRequested() {
            if (bar.modelData?.name === Hyprland.focusedMonitor?.name)
                systemMenu.open = !systemMenu.open;
        }
    }

    BarInk { id: tone; screen: bar.screen }

    // Sin banda de fondo, como en macOS: solo texto e iconos, con una sombra suave para que se lean.
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: tone.shadow
            shadowBlur: 0.4
            shadowVerticalOffset: 1
            autoPaddingEnabled: false
        }

        Row {
            anchors {
                left: parent.left
                leftMargin: 6
                verticalCenter: parent.verticalCenter
            }
            height: parent.height
            spacing: 2

            // Las apps propias ya llevan sus semáforos en la ventana: aquí no se repiten.
            Item {
                visible: bar.activeWindow !== null && bar.shellWindow === null
                width: lights.width + 12
                height: parent.height
                WindowControls { id: lights; anchors.centerIn: parent }
            }

            MenuButton {
                id: systemMenu
                ink: tone.ink
                image: Distro.logoSource
                icon: Distro.logoSource.toString() === "" ? "logo" : ""
                entries: [
                    { text: "Acerca de este sistema", action: () => SettingsApp.show("About.qml") },
                    { separator: true },
                    { text: "Ajustes del sistema…", action: () => SettingsApp.show() },
                    { separator: true },
                    { text: "Reposo", command: ["systemctl", "suspend"] },
                    { text: "Reiniciar…", action: () => Alerts.restart() },
                    { text: "Apagar equipo…", action: () => Alerts.shutdown() },
                    { separator: true }
                ].concat(System.tools.hyprlock === true ? [{ text: "Bloquear pantalla", command: ["hyprlock"] }] : [],
                         [{ text: "Cerrar sesión de " + System.userName + "…", action: () => Alerts.logout() }])
            }

            MenuButton {
                ink: tone.ink
                text: bar.appName
                bold: true
                entries: [
                    { text: "Minimizar", dispatch: "movetoworkspacesilent special:minimized" },
                    { separator: true },
                    { text: "Cerrar ventana", hint: "Super+Q", dispatch: "killactive" }
                ]
            }

            Repeater {
                model: bar.appMenu
                MenuButton {
                    required property var modelData
                    ink: tone.ink
                    text: modelData.text
                    entries: modelData.submenu
                }
            }
        }

        Row {
            anchors {
                right: parent.right
                rightMargin: Theme.spacing
                verticalCenter: parent.verticalCenter
            }
            spacing: 4

            StatusItems { anchors.verticalCenter: parent.verticalCenter; ink: tone.ink }

            BarButton { ink: tone.ink; icon: "search"; active: Spotlight.open; onTapped: Spotlight.toggle() }
            BarButton {
                ink: tone.ink
                icon: Settings.options.dnd ? "moon" : "bell"
                badge: Notifications.count
                active: Panels.current === "notifications"
                onTapped: Panels.toggle("notifications")
            }
            BarButton { ink: tone.ink; icon: "controls"; active: ControlCenter.open; onTapped: ControlCenter.toggle() }

            Item {
                width: clockLabel.implicitWidth + 12
                height: Settings.options.barHeight - 6
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    id: clockPad
                    anchors.fill: parent
                    radius: Theme.radiusMenuBarItem
                    color: Panels.current === "calendar" || clockHover.hovered ? Qt.alpha(tone.ink, 0.16) : "transparent"
                    Behavior on color { ColorAnimation { duration: 90 } }
                    Squish { target: clockPad; pressed: clockTap.pressed; pressGrow: 0.04; pressFlatten: 0.05 }
                }
                Label {
                    id: clockLabel
                    anchors.centerIn: parent
                    text: bar.clockText
                    color: tone.ink
                }
                HoverHandler { id: clockHover }
                TapHandler { id: clockTap; onTapped: Panels.toggle("calendar") }
            }
        }
    }
}
