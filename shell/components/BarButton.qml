import QtQuick
import qs.services

// Botón de icono de la barra (derecha). `badge` > 0 muestra un contador.
Item {
    id: root

    property string icon
    property color iconColor: Theme.text
    property bool active: false
    property int badge: 0
    signal tapped()

    implicitWidth: 30
    height: Settings.options.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 5
        color: root.active ? Theme.accent : (hover.hovered ? Theme.highlight : "transparent")
    }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: 16
        color: root.active ? "white" : root.iconColor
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
    TapHandler { onTapped: root.tapped() }
}
