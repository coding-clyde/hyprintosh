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
    radius: 6
    color: Theme.highlight
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : Theme.glassBorder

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
        visible: input.text === "" && !input.activeFocus
        anchors {
            left: parent.left
            leftMargin: 8
            verticalCenter: parent.verticalCenter
        }
        text: root.placeholder
        color: Theme.textSecondary
    }
}
