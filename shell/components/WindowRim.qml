import QtQuick
import qs.services

// Remate de una ventana flotante: trazo fino y reflejo especular del borde (el mismo de Ajustes).
// Ponlo como último hijo de la ventana. Sigue el radio de Hyprland (`rounding`, 16 en hyprintosh-glass.lua).
Item {
    anchors.fill: parent
    z: 1000
    enabled: false

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusWindow
        color: "transparent"
        border.width: 1
        border.color: Theme.windowStroke
    }
    GlassRim {
        anchors.fill: parent
        radius: Theme.radiusWindow
        visible: Theme.liquid
    }
}
