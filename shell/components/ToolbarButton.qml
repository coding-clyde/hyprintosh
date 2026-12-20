import QtQuick
import qs.components
import qs.services

// Botón de icono dentro de una ToolbarGroup (28 px en XL, 20 en Medium). Se aplasta al pulsar.
Item {
    id: root
    property string icon
    property bool enabledState: true
    property int size: 28
    signal tapped()

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Rectangle {
        id: pad
        anchors.fill: parent
        radius: height / 2
        color: hover.hovered && root.enabledState ? Theme.controlFill : "transparent"
        Behavior on color { ColorAnimation { duration: 90 } }
        Squish { target: pad; pressed: tap.pressed && root.enabledState; pressGrow: -0.08; pressFlatten: 0 }
    }
    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: Math.round(root.size * 0.57)
        color: root.enabledState ? Theme.toolbarSymbol : Theme.toolbarSymbolDisabled
    }
    HoverHandler { id: hover }
    TapHandler { id: tap; enabled: root.enabledState; onTapped: root.tapped() }
}
