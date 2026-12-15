import QtQuick
import qs.services

// Control deslizante: value va de from a to.
Item {
    id: root
    property real value: 0
    property real from: 0
    property real to: 1
    signal moved(real value)

    implicitHeight: 28
    implicitWidth: 200

    readonly property real fraction: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 8
        radius: 4
        color: Theme.glassBorder

        Rectangle {
            width: Math.max(track.height, track.width * root.fraction)
            height: parent.height
            radius: 4
            color: Theme.accent
        }
    }

    MouseArea {
        anchors.fill: parent
        function update(x) {
            root.moved(root.from + Math.max(0, Math.min(1, x / width)) * (root.to - root.from));
        }
        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => { if (pressed) update(mouse.x); }
    }
}
