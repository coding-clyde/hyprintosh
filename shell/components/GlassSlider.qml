import QtQuick
import qs.services

// Control deslizante: value va de from a to. El pomo es una lente de cristal líquido sobre la pista.
Item {
    id: root
    property real value: 0
    property real from: 0
    property real to: 1
    signal moved(real value)

    implicitHeight: 28
    implicitWidth: 200

    readonly property real fraction: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0

    Item {
        id: stage
        anchors.fill: parent

        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 8
            radius: 4
            color: Theme.glassBorder

            Rectangle {
                width: Math.max(track.height, knob.x + knob.width / 2)
                height: parent.height
                radius: 4
                color: Theme.accent
            }
        }
    }

    GlassLens {
        id: knob
        backdrop: stage
        width: 30
        height: 22
        anchors.verticalCenter: parent.verticalCenter
        x: root.fraction * (root.width - width)
        refraction: 0.9
        blur: 0.05
        tint: Theme.dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.70)
        tracking: true
    }

    MouseArea {
        anchors.fill: parent
        function update(x) {
            root.moved(root.from + Math.max(0, Math.min(1, (x - knob.width / 2) / (width - knob.width))) * (root.to - root.from));
        }
        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => { if (pressed) update(mouse.x); }
    }
}
