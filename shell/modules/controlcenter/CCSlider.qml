import QtQuick
import qs.components
import qs.services

// Barra ancha en cápsula con el icono dentro (Pantalla, Sonido, Micrófono). value va de 0 a 1.
Item {
    id: root

    property string icon
    property real value: 0
    signal moved(real value)

    implicitHeight: 24

    readonly property real fraction: Math.max(0, Math.min(1, value))

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.controlFillHover

        Rectangle {
            width: parent.height + root.fraction * (parent.width - parent.height)
            height: parent.height
            radius: height / 2
            color: "white"
            border.width: 1
            border.color: "#1f000000"
        }
    }

    Icon {
        anchors {
            left: parent.left
            leftMargin: 5
            verticalCenter: parent.verticalCenter
        }
        name: root.icon
        size: 14
        color: "#6e6e73"
    }

    MouseArea {
        anchors.fill: parent
        preventStealing: true
        function update(x) {
            root.moved(Math.max(0, Math.min(1, (x - height / 2) / (width - height))));
        }
        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => { if (pressed) update(mouse.x); }
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
