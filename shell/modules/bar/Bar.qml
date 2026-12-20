import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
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

    readonly property var activeWindow: Hyprland.activeToplevel?.lastIpcObject ?? null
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
                { text: "Nuevo", dispatch: sc("CTRL", "N") },
                { text: "Abrir…", dispatch: sc("CTRL", "O") },
                { text: "Guardar", dispatch: sc("CTRL", "S") },
                { text: "Guardar como…", dispatch: sc("CTRL SHIFT", "S") },
                { separator: true },
                { text: "Cerrar ventana", dispatch: "killactive" }
            ] });
        }
        if (bar.isBrowser) {
            out.push({ text: "Pestañas", submenu: [
                { text: "Nueva pestaña", dispatch: sc("CTRL", "T") },
                { text: "Nueva ventana", dispatch: sc("CTRL", "N") },
                { text: "Cerrar pestaña", dispatch: sc("CTRL", "W") },
                { separator: true },
                { text: "Recargar", dispatch: sc("CTRL", "R") },
                { text: "Historial", dispatch: sc("CTRL", "H") },
                { text: "Descargas", dispatch: sc("CTRL", "J") },
                { text: "Buscar en la página", dispatch: sc("CTRL", "F") }
            ] });
        }
        out.push({ text: "Edición", submenu: [
            { text: "Deshacer", dispatch: sc("CTRL", "Z") },
            { text: "Rehacer", dispatch: sc("CTRL SHIFT", "Z") },
            { separator: true },
            { text: "Cortar", dispatch: sc("CTRL", "X") },
            { text: "Copiar", dispatch: sc("CTRL", "C") },
            { text: "Pegar", dispatch: sc("CTRL", "V") },
            { text: "Seleccionar todo", dispatch: sc("CTRL", "A") },
            { separator: true },
            { text: "Buscar…", dispatch: sc("CTRL", "F") }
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
        out.push({ separator: true });
        out.push({ text: "Cerrar ventana", dispatch: "killactive" });
        return out;
    }

    SystemClock {
        id: clock
        precision: Settings.options.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    GlassSurface {
        anchors.fill: parent
        radius: 0
        rim: false      // barra a todo el ancho: el reflejo de capa no aporta y cuesta

        Row {
            anchors {
                left: parent.left
                leftMargin: 6
                verticalCenter: parent.verticalCenter
            }
            height: parent.height
            spacing: 2

            Item {
                width: lights.width + 12
                height: parent.height
                WindowControls { id: lights; anchors.centerIn: parent }
            }

            MenuButton {
                image: Distro.logoSource
                icon: Distro.logoSource.toString() === "" ? "logo" : ""
                entries: [
                    { text: "Acerca de este sistema", action: () => SettingsApp.show("About.qml") },
                    { text: "Ajustes…", action: () => SettingsApp.show() },
                    { separator: true },
                    { text: "Reiniciar", command: ["systemctl", "reboot"] },
                    { text: "Apagar", command: ["systemctl", "poweroff"] },
                    { separator: true },
                    { text: "Cerrar sesión", dispatch: "exit" }
                ]
            }

            MenuButton {
                text: bar.appName
                bold: true
                entries: bar.appMenu
            }
        }

        Row {
            anchors {
                right: parent.right
                rightMargin: Theme.spacing
                verticalCenter: parent.verticalCenter
            }
            spacing: 4

            StatusItems { anchors.verticalCenter: parent.verticalCenter }

            BarButton { icon: "search"; active: Spotlight.open; onTapped: Spotlight.toggle() }
            BarButton {
                icon: Settings.options.dnd ? "moon" : "bell"
                badge: Notifications.count
                active: Panels.current === "notifications"
                onTapped: Panels.toggle("notifications")
            }
            BarButton { icon: "controls"; active: ControlCenter.open; onTapped: ControlCenter.toggle() }

            Item {
                width: clockLabel.implicitWidth + 12
                height: Settings.options.barHeight - 6
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    id: clockPad
                    anchors.fill: parent
                    radius: Theme.radiusMenuBarItem
                    color: Panels.current === "calendar" || clockHover.hovered ? Theme.menuBarSelection : "transparent"
                    Behavior on color { ColorAnimation { duration: 90 } }
                    Squish { target: clockPad; pressed: clockTap.pressed; pressGrow: 0.04; pressFlatten: 0.05 }
                }
                Label {
                    id: clockLabel
                    anchors.centerIn: parent
                    text: Qt.formatDateTime(clock.date, Settings.options.clockFormat + (Settings.options.clockSeconds ? ":ss" : ""))
                    color: Theme.text
                }
                HoverHandler { id: clockHover }
                TapHandler { id: clockTap; onTapped: Panels.toggle("calendar") }
            }
        }
    }
}
