import QtQuick
import qs.components
import qs.services

Rectangle {
    id: root
    property string title
    property string subtitle
    property bool active: false
    property bool available: true
    property string icon: ""
    signal toggled()

    implicitWidth: 160
    implicitHeight: 58
    radius: 14
    opacity: available ? 1 : 0.45
    color: active ? Theme.accent : Theme.highlight
    border.width: 1
    border.color: active ? Qt.rgba(1, 1, 1, 0.22) : Theme.separator

    Behavior on color { ColorAnimation { duration: Theme.animationMs } }

    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
        height: parent.height / 2
        radius: parent.radius - 1
        gradient: Gradient {
            GradientStop { position: 0; color: root.active ? "#33ffffff" : Theme.innerGlow }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Squish { target: root; pressed: tap.pressed && root.available; pressGrow: 0.03; pressFlatten: 0.04 }

    Icon {
        visible: root.icon !== ""
        anchors {
            left: parent.left
            leftMargin: 12
            verticalCenter: parent.verticalCenter
        }
        name: root.icon
        size: 20
        color: root.active ? "white" : Theme.text
    }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            leftMargin: root.icon !== "" ? 42 : 12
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
            visible: root.subtitle !== ""
            width: parent.width
            text: root.subtitle
            font.pixelSize: 11
            elide: Text.ElideRight
            color: root.active ? "#d0ffffff" : Theme.textSecondary
        }
    }

    TapHandler {
        id: tap
        enabled: root.available
        onTapped: root.toggled()
    }
}
