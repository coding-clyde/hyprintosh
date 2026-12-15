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

    readonly property string appName: {
        const c = Hyprland.activeToplevel?.lastIpcObject?.class;
        return c ? c.charAt(0).toUpperCase() + c.slice(1) : "Escritorio";
    }

    function shortcut(mods, key) {
        return { dispatch: "sendshortcut " + mods + ", " + key + ", activewindow" };
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    GlassSurface {
        anchors.fill: parent
        radius: 0

        Row {
            anchors {
                left: parent.left
                leftMargin: 6
                verticalCenter: parent.verticalCenter
            }
            height: parent.height

            MenuButton {
                text: "Hyprintosh"
                bold: true
                entries: [
                    { text: "Ajustes del Sistema…", action: () => SettingsApp.show() },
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
                entries: [
                    { text: "Cerrar ventana", dispatch: "killactive" }
                ]
            }

            MenuButton {
                text: "Archivo"
                entries: [
                    { text: "Nuevo", dispatch: bar.shortcut("CTRL", "N").dispatch },
                    { text: "Abrir…", dispatch: bar.shortcut("CTRL", "O").dispatch },
                    { text: "Guardar", dispatch: bar.shortcut("CTRL", "S").dispatch },
                    { separator: true },
                    { text: "Cerrar ventana", dispatch: "killactive" }
                ]
            }

            MenuButton {
                text: "Edición"
                entries: [
                    { text: "Deshacer", dispatch: bar.shortcut("CTRL", "Z").dispatch },
                    { text: "Rehacer", dispatch: bar.shortcut("CTRL SHIFT", "Z").dispatch },
                    { separator: true },
                    { text: "Cortar", dispatch: bar.shortcut("CTRL", "X").dispatch },
                    { text: "Copiar", dispatch: bar.shortcut("CTRL", "C").dispatch },
                    { text: "Pegar", dispatch: bar.shortcut("CTRL", "V").dispatch },
                    { text: "Seleccionar todo", dispatch: bar.shortcut("CTRL", "A").dispatch }
                ]
            }

            MenuButton {
                text: "Visualización"
                entries: [
                    { text: "Pantalla completa", dispatch: "fullscreen 0" },
                    { text: "Monocle", dispatch: "fullscreen 1" },
                    { separator: true },
                    { text: "Alternar flotante", dispatch: "togglefloating" }
                ]
            }

            MenuButton {
                text: "Ventana"
                entries: [
                    { text: "Minimizar", dispatch: "movetoworkspacesilent special:minimized" },
                    { text: "Alternar flotante", dispatch: "togglefloating" },
                    { text: "Alternar división", dispatch: "layoutmsg togglesplit" }
                ]
            }

            MenuButton {
                text: "Ayuda"
                entries: [
                    { text: "Documentación de Hyprland", command: ["xdg-open", "https://wiki.hypr.land"] }
                ]
            }
        }

        Row {
            anchors {
                right: parent.right
                rightMargin: Theme.spacing
                verticalCenter: parent.verticalCenter
            }
            spacing: 16

            StatusItems {}

            Item {
                width: ccLabel.implicitWidth + 12
                height: Settings.options.barHeight - 6
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    anchors.fill: parent
                    radius: 5
                    color: ControlCenter.open ? Theme.accent : (ccHover.hovered ? Theme.highlight : "transparent")
                }
                Label {
                    id: ccLabel
                    anchors.centerIn: parent
                    text: "Control"
                    color: ControlCenter.open ? "white" : Theme.text
                }
                HoverHandler { id: ccHover }
                TapHandler { onTapped: ControlCenter.toggle() }
            }

            Label {
                text: Qt.formatDateTime(clock.date, Settings.options.clockFormat)
            }
        }
    }
}
