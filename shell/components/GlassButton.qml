import QtQuick
import qs.components
import qs.services

// Botón rectangular redondeado del kit. Al pulsar se aplasta y rebota (Squish). prominent = botón de acento.
Rectangle {
    id: root
    property string text
    property bool enabled: true
    property bool prominent: false
    signal clicked()

    implicitWidth: label.implicitWidth + 26
    implicitHeight: 24
    radius: height > 32 ? 10 : 6
    opacity: enabled ? 1 : 0.45
    color: prominent ? (hover.hovered && enabled ? Qt.lighter(Theme.accent, 1.12) : Theme.accent)
                     : (hover.hovered && enabled ? Theme.controlFillHover : Theme.controlFill)
    border.width: 1
    border.color: prominent ? Qt.rgba(1, 1, 1, 0.22) : Theme.separator

    Behavior on color { ColorAnimation { duration: Theme.animationMs / 2 } }

    // Brillo superior: la mitad de arriba capta luz.
    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
        height: parent.height / 2
        radius: parent.radius - 1
        gradient: Gradient {
            GradientStop { position: 0; color: root.prominent ? "#38ffffff" : Theme.innerGlow }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Label {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.prominent ? "white" : Theme.text
    }

    Squish { target: root; pressed: tap.pressed && root.enabled; pressGrow: 0.045; pressFlatten: 0.05 }

    HoverHandler { id: hover }
    TapHandler {
        id: tap
        enabled: root.enabled
        onTapped: root.clicked()
    }
}
