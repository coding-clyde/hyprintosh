import QtQuick
import qs.components
import qs.services

// Control segmentado. model: [{ value, text }]
// La pastilla de cristal se desliza con un muelle y se estira al viajar de un segmento a otro.
Item {
    id: root
    property var model: []
    property var current
    signal picked(var value)

    // Si la selección está en otro control, la pastilla se esconde.
    onCurrentChanged: if (!(model ?? []).some(m => m.value === current)) thumb.tw = 0

    implicitWidth: row.implicitWidth + 4
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.controlFill
    }

    // Pastilla seleccionada. tx/tw los fija el segmento activo.
    Rectangle {
        id: thumb
        property real tx: 0
        property real tw: 0
        property bool ready: false
        visible: tw > 0
        y: 2
        x: tx
        width: tw
        height: root.height - 4
        radius: height / 2
        color: Theme.accent
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.22)

        Behavior on x {
            enabled: thumb.ready && !Settings.options.reduceMotion
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.05 }
        }
        Behavior on width {
            enabled: thumb.ready && !Settings.options.reduceMotion
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.05 }
        }
        Behavior on color { ColorAnimation { duration: Theme.animationMs } }

        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: parent.height / 2
            radius: parent.radius - 1
            gradient: Gradient {
                GradientStop { position: 0; color: "#38ffffff" }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        property real lastX: 0
        onXChanged: {
            if (ready)
                squish.kick(x - lastX, 0);
            lastX = x;
        }
        Squish { id: squish; target: thumb; stretchGain: 0.01 }
    }

    Row {
        id: row
        x: 2
        spacing: 0
        height: parent.height

        Repeater {
            model: root.model
            delegate: Item {
                id: seg
                required property var modelData
                readonly property bool selected: modelData.value === root.current

                width: txt.implicitWidth + 24
                height: row.height

                function report() {
                    if (selected) {
                        thumb.tx = x + row.x;
                        thumb.tw = width;
                    }
                }
                onSelectedChanged: report()
                onXChanged: report()
                onWidthChanged: report()
                Component.onCompleted: report()

                Label {
                    id: txt
                    anchors.centerIn: parent
                    text: seg.modelData.text
                    color: seg.selected ? "white" : Theme.text
                }
                TapHandler { onTapped: root.picked(seg.modelData.value) }
            }
        }
    }

    // Tras la primera colocación la pastilla ya se anima; antes aparece sin viajar desde la izquierda.
    Component.onCompleted: Qt.callLater(() => thumb.ready = true)
}
