import QtQuick
import qs.services

// Botón de icono de la barra (derecha). `badge` > 0 muestra un contador.
Item {
    id: root

    property string icon
    property color ink: Theme.text
    property color iconColor: ink
    property bool active: false
    property int badge: 0
    signal tapped()

    implicitWidth: 30
    height: Settings.options.barHeight

    Rectangle {
        id: pad
        anchors.fill: parent
        anchors.margins: 2
        radius: Theme.radiusMenuBarItem
        color: root.active || hover.hovered ? Qt.alpha(root.ink, 0.16) : "transparent"
        Behavior on color { ColorAnimation { duration: 90 } }
        Squish { target: pad; pressed: tap.pressed; pressGrow: 0.04; pressFlatten: 0.05 }
    }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: 16
        color: root.iconColor
    }

    Rectangle {
        visible: root.badge > 0
        width: 8
        height: 8
        radius: 4
        color: "#ff453a"
        anchors { top: parent.top; right: parent.right; topMargin: 4; rightMargin: 5 }
    }

    HoverHandler { id: hover }
    TapHandler { id: tap; onTapped: root.tapped() }
}
