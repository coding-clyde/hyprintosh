import QtQuick
import qs.components
import qs.services

Rectangle {
    id: root
    property string title
    property string subtitle
    property bool active: false
    property bool available: true
    signal toggled()

    implicitWidth: 160
    implicitHeight: 58
    radius: 12
    opacity: available ? 1 : 0.45
    color: active ? Theme.accent : Theme.highlight

    Behavior on color { ColorAnimation { duration: Theme.animationMs } }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            leftMargin: 12
            rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            text: root.title
            font.bold: true
            elide: Text.ElideRight
            color: root.active ? "white" : Theme.text
        }
        Label {
            width: parent.width
            text: root.subtitle
            font.pixelSize: 11
            elide: Text.ElideRight
            color: root.active ? "#d0ffffff" : Theme.textSecondary
        }
    }

    TapHandler {
        enabled: root.available
        onTapped: root.toggled()
    }
}
