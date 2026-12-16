import Quickshell.Hyprland
import QtQuick
import qs.components
import qs.services

// Botones de ventana estilo macOS para la ventana activa: cerrar, minimizar y monocle.
// Actúan sobre la ventana real enfocada (Hyprland); sin ventana activa quedan en gris.
Row {
    id: root
    spacing: 8

    readonly property bool hasWindow: Hyprland.activeToplevel !== null

    component Light: Item {
        id: light
        property color tint
        property string glyph
        signal clicked()
        width: 13
        height: 13
        Rectangle {
            anchors.fill: parent
            radius: 6.5
            color: root.hasWindow ? light.tint : (Theme.dark ? "#55ffffff" : "#33000000")
            border.width: 1
            border.color: "#26000000"
        }
        Icon {
            visible: root.hasWindow && area.containsMouse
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
            enabled: root.hasWindow
            onClicked: light.clicked()
        }
    }

    Light { tint: "#ff5f57"; glyph: "close"; onClicked: Hyprland.dispatch("killactive") }
    Light { tint: "#febc2e"; glyph: "minimize"; onClicked: Hyprland.dispatch("movetoworkspacesilent special:minimized") }
    Light { tint: "#28c840"; glyph: "monocle"; onClicked: Hyprland.dispatch("fullscreen 1") }
}
