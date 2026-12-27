import QtQuick
import qs.components
import qs.services

// Botón redondo del Centro de control con su nombre debajo.
Item {
    id: root

    property string icon
    property string title
    property bool active: false
    property bool available: true
    signal toggled()

    implicitHeight: 62
    opacity: available ? 1 : 0.45

    Rectangle {
        id: dot
        width: 40
        height: 40
        radius: 20
        anchors.horizontalCenter: parent.horizontalCenter
        color: root.active ? Theme.accent : Theme.controlFillHover
        Behavior on color { ColorAnimation { duration: Theme.animationMs } }
        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 19
            color: root.active ? "white" : Theme.text
        }
        Squish { target: dot; pressed: tap.pressed && root.available }
    }

    Label {
        anchors {
            top: dot.bottom
            topMargin: 4
            left: parent.left
            right: parent.right
        }
        horizontalAlignment: Text.AlignHCenter
        text: root.title
        font.pixelSize: 10
        elide: Text.ElideRight
    }

    TapHandler {
        id: tap
        enabled: root.available
        onTapped: root.toggled()
    }
}
