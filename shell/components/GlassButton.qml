import QtQuick
import qs.components
import qs.services

Rectangle {
    id: root
    property string text
    property bool enabled: true
    signal clicked()

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 28
    radius: 6
    opacity: enabled ? 1 : 0.45
    color: hover.hovered && enabled ? Theme.accent : Theme.highlight

    Label {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: hover.hovered && root.enabled ? "white" : Theme.text
    }
    HoverHandler { id: hover }
    TapHandler {
        enabled: root.enabled
        onTapped: root.clicked()
    }
}
