import QtQuick
import qs.services

Rectangle {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: 40
    implicitHeight: 24
    radius: 12
    color: checked ? Theme.accent : Theme.glassBorder
    Behavior on color { ColorAnimation { duration: Theme.animationMs } }

    Rectangle {
        width: 20
        height: 20
        radius: 10
        y: 2
        x: root.checked ? parent.width - width - 2 : 2
        color: "white"
        Behavior on x { NumberAnimation { duration: Theme.animationMs; easing.type: Easing.OutCubic } }
    }

    TapHandler { onTapped: root.toggled() }
}
