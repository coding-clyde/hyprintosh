import QtQuick
import qs.components
import qs.services

// Control segmentado. model: [{ value, text }]
Row {
    id: root
    property var model: []
    property var current
    signal picked(var value)

    spacing: 2

    Repeater {
        model: root.model
        delegate: Rectangle {
            required property var modelData
            width: txt.implicitWidth + 22
            height: 28
            radius: 6
            color: modelData.value === root.current ? Theme.accent : Theme.highlight

            Label {
                id: txt
                anchors.centerIn: parent
                text: modelData.text
                color: modelData.value === root.current ? "white" : Theme.text
            }
            TapHandler { onTapped: root.picked(modelData.value) }
        }
    }
}
