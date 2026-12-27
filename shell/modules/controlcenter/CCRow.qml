import QtQuick
import qs.components
import qs.services

// Fila de conectividad: icono en círculo (azul si está activo), título y estado. Pulsar alterna.
Item {
    id: root

    property string icon
    property string title
    property string subtitle
    property bool active: false
    property bool available: true
    signal toggled()

    implicitHeight: 38
    opacity: available ? 1 : 0.45

    Rectangle {
        id: dot
        width: 34
        height: 34
        radius: 17
        anchors.verticalCenter: parent.verticalCenter
        color: root.active ? Theme.accent : Theme.controlFillHover
        Behavior on color { ColorAnimation { duration: Theme.animationMs } }
        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 17
            color: root.active ? "white" : Theme.text
        }
        Squish { target: dot; pressed: tap.pressed && root.available }
    }

    Column {
        anchors {
            left: dot.right
            leftMargin: 8
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            text: root.title
            font.bold: true
            font.pixelSize: 12
            elide: Text.ElideRight
        }
        Label {
            visible: root.subtitle !== ""
            width: parent.width
            text: root.subtitle
            font.pixelSize: 11
            color: Theme.textSecondary
            elide: Text.ElideRight
        }
    }

    TapHandler {
        id: tap
        enabled: root.available
        onTapped: root.toggled()
    }
}
