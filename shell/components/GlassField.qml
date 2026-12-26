import QtQuick
import qs.components
import qs.services

Rectangle {
    id: root
    property alias text: input.text
    property string placeholder
    property bool password: false
    signal committed(string value)
    signal accepted()
    signal escaped()

    function focusInput() {
        input.forceActiveFocus();
        input.selectAll();
    }

    implicitWidth: 200
    implicitHeight: 28
    radius: Theme.radiusField
    color: Theme.controlFill
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : Theme.separator
    Behavior on border.color { ColorAnimation { duration: Theme.animationMs / 2 } }

    // Anillo de foco: aparece con un pequeño rebote.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: root.radius + 3
        color: "transparent"
        border.width: 3
        border.color: Qt.alpha(Theme.accent, 0.40)
        opacity: input.activeFocus ? 1 : 0
        scale: input.activeFocus ? 1 : 1.06
        Behavior on opacity { NumberAnimation { duration: Theme.animationMs / 2 } }
        Behavior on scale {
            enabled: !Settings.options.reduceMotion
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.001 }
        }
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.margins: 8
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        selectionColor: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        selectByMouse: true
        clip: true
        onEditingFinished: root.committed(text)
        onAccepted: root.accepted()
        Keys.onEscapePressed: root.escaped()
    }

    Label {
        visible: input.text === "" && input.preeditText === ""     // como en macOS, sigue visible con el cursor dentro
        anchors {
            left: parent.left
            leftMargin: 8
            verticalCenter: parent.verticalCenter
        }
        text: root.placeholder
        color: Theme.textSecondary
    }
}
