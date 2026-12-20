import QtQuick
import qs.components
import qs.services

// Semáforos de la ventana (kit macOS 27: círculos de 14 px). Actúan sobre la ventana activa de Hyprland,
// igual que los de la barra de menús: cerrar, minimizar y monocle. `active` false = ventana sin foco (grises).
Row {
    id: root
    property bool active: true
    spacing: 6

    component Light: Item {
        id: light
        property color tint
        property string glyph
        signal clicked()
        width: 14
        height: 14

        Rectangle {
            id: dot
            anchors.fill: parent
            radius: Theme.radiusStoplight
            color: root.active ? light.tint : Theme.stoplightInactive
            border.width: 1
            border.color: "#26000000"
            Behavior on color { ColorAnimation { duration: 120 } }
            // Brillo de arriba: las sombras interiores del kit.
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: parent.height / 2
                radius: parent.radius - 1
                opacity: root.active ? 1 : 0
                gradient: Gradient {
                    GradientStop { position: 0; color: "#59ffffff" }
                    GradientStop { position: 1; color: "transparent" }
                }
            }
            Squish { target: dot; pressed: area.pressed; pressGrow: -0.12; pressFlatten: 0 }
        }
        Icon {
            visible: root.active && area.containsMouse
            anchors.centerIn: parent
            size: 9
            name: light.glyph
            color: "#cc000000"
        }
        MouseArea {
            id: area
            anchors.fill: parent
            anchors.margins: -2
            hoverEnabled: true
            onClicked: light.clicked()
        }
    }

    Light { tint: Theme.stoplightClose; glyph: "close"; onClicked: Hypr.dispatch("killactive") }
    Light { tint: Theme.stoplightMinimize; glyph: "minimize"; onClicked: Hypr.dispatch("movetoworkspacesilent special:minimized") }
    Light { tint: Theme.stoplightZoom; glyph: "monocle"; onClicked: Hypr.dispatch("fullscreen 1") }
}
