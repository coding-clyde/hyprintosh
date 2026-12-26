import QtQuick
import qs.services

// Interruptor estilo macOS: pomo blanco que se vuelve cristal líquido al agarrarlo.
// Se puede pulsar o arrastrar. Al pulsar el pomo se ensancha y se aplasta; al soltar rebota con un muelle.
Item {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: 44
    implicitHeight: 26

    property bool dragging: false
    property real dragX: 0
    readonly property real minX: 2
    readonly property real maxX: width - knob.width - 2

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.controlFillHover
        Behavior on color { ColorAnimation { duration: Theme.animationMs } }

        // Profundidad: sombra interior en la parte de arriba de la pista.
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: parent.height / 2
            radius: parent.radius - 1
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.dark ? "#26000000" : "#1a000000" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    GlassLens {
        id: knob
        backdrop: track
        width: 30
        height: 22
        y: (root.height - height) / 2
        x: root.dragging ? root.dragX : (root.checked ? root.maxX : root.minX)
        refraction: 0.9
        blur: 0.05
        tint: Theme.dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.70)
        tracking: true

        Behavior on x {
            enabled: !root.dragging && !Settings.options.reduceMotion
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping * 0.8; mass: Theme.springMass; epsilon: 0.05 }
        }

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
            opacity: area.pressed || root.dragging ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Squish { id: squish; target: knob; pressed: area.pressed; pressGrow: 0.12; pressFlatten: 0.10; stretchGain: 0.02 }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        property real startX: 0
        property bool moved: false
        onPressed: mouse => {
            startX = mouse.x;
            moved = false;
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            if (Math.abs(mouse.x - startX) > 3)
                moved = true;
            if (moved) {
                root.dragging = true;
                root.dragX = Math.max(root.minX, Math.min(root.maxX, mouse.x - knob.width / 2));
            }
        }
        onReleased: {
            if (root.dragging) {
                const wantOn = root.dragX + knob.width / 2 > root.width / 2;
                root.dragging = false;
                if (wantOn !== root.checked)
                    root.toggled();
            } else {
                root.toggled();
            }
        }
        onCanceled: root.dragging = false
    }
}
