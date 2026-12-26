import QtQuick
import qs.services

// Control deslizante: value va de from a to. El pomo es blanco y se vuelve lente de cristal líquido al agarrarlo.
// Al agarrarlo crece; al arrastrarlo se estira en la dirección del movimiento y rebota al soltarlo.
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
            color: Theme.controlFillHover

            Rectangle {
                width: Math.max(track.height, knob.x + knob.width / 2)
                height: parent.height
                radius: 4
                color: Theme.accent
            }
            // Sombra interior de la pista.
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: parent.height / 2
                radius: 3
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.dark ? "#26000000" : "#1a000000" }
                    GradientStop { position: 1; color: "transparent" }
                }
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

        property real lastX: 0
        Component.onCompleted: lastX = x
        Connections {
            target: knob
            function onXChanged() {
                squish.kick(knob.x - knob.lastX, 0);
                knob.lastX = knob.x;
            }
        }
        // En reposo el pomo es blanco sólido, como en macOS; la lente solo asoma mientras se agarra.
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: "white"
            border.width: 1
            border.color: "#1a000000"
            opacity: area.pressed ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Squish { id: squish; target: knob; pressed: area.pressed; pressGrow: 0.14; pressFlatten: 0.06; stretchGain: 0.016 }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        function update(x) {
            root.moved(root.from + Math.max(0, Math.min(1, (x - knob.width / 2) / (width - knob.width))) * (root.to - root.from));
        }
        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => { if (pressed) update(mouse.x); }
    }
}
