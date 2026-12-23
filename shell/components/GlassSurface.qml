import QtQuick
import qs.services

// Superficie de Liquid Glass: material muy translúcido (el desenfoque, el color y la refracción
// del fondo los pone el compositor: hypr/hyprintosh-glass.lua y hyprglass) y el canto de GlassRim.
Rectangle {
    id: root

    property bool rim: true          // canto de cristal (apágalo en barras a todo el ancho)
    property real gloss: 1           // intensidad del canto

    color: Theme.glass
    radius: Theme.radius
    border.width: Theme.glassBorderWidth
    border.color: Theme.glassBorder

    Behavior on color {
        ColorAnimation { duration: Theme.animationMs }
    }

    GlassRim {
        visible: root.rim && !Settings.options.reduceTransparency
        anchors.fill: parent
        radius: root.radius
        strength: root.gloss
        z: 100
    }
}
