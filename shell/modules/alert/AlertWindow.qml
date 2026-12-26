import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

// Alerta modal del kit de macOS 27: 260 px, título y mensaje a la izquierda y dos botones
// en cápsula. Intro acepta, Esc cancela y el clic fuera no hace nada.
PanelWindow {
    id: win

    property var modelData
    readonly property var alert: Alerts.current

    screen: modelData
    visible: alert !== null && modelData?.name === Hyprland.focusedMonitor?.name

    WlrLayershell.namespace: "hyprintosh-alert"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Alerts.cancel()
        Keys.onReturnPressed: Alerts.accept()
        Keys.onEnterPressed: Alerts.accept()
    }

    GlassSurface {
        id: card
        width: 260
        height: body.implicitHeight + 40
        radius: 32
        color: Theme.matUltraThick
        x: Math.round((win.width - width) / 2)
        y: Math.round((win.height - height) * 0.42)

        PopIn { target: card; shown: win.visible; origin: Item.Center }

        Column {
            id: body
            x: 16
            y: 24
            width: card.width - 32
            spacing: 8

            Label {
                x: 6
                width: parent.width - 12
                text: win.alert?.title ?? ""
                wrapMode: Text.WordWrap
                font.bold: true
                font.pixelSize: 13
            }

            Label {
                x: 6
                width: parent.width - 12
                text: win.alert ? win.alert.message(Alerts.remaining) : ""
                wrapMode: Text.WordWrap
                font.pixelSize: 11
            }

            Row {
                topPadding: 8
                spacing: 8

                GlassButton {
                    width: (body.width - 8) / 2
                    height: 32
                    radius: 16
                    border.width: 0
                    text: "Cancelar"
                    onClicked: Alerts.cancel()
                }

                GlassButton {
                    width: (body.width - 8) / 2
                    height: 32
                    radius: 16
                    border.width: 0
                    prominent: true
                    text: win.alert?.accept ?? ""
                    onClicked: Alerts.accept()
                }
            }
        }
    }
}
