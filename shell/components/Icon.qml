import QtQuick
import QtQuick.Effects
import qs.services

// Icono monocromo propio (assets/icons/<name>.svg) teñido con `color`.
Item {
    id: root

    property string name
    property color color: Theme.text
    property int size: 16

    implicitWidth: size
    implicitHeight: size

    Image {
        id: img
        anchors.fill: parent
        source: root.name !== "" ? Qt.resolvedUrl("../assets/icons/" + root.name + ".svg") : ""
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        smooth: true
        visible: false
    }

    MultiEffect {
        anchors.fill: img
        source: img
        colorization: 1.0
        colorizationColor: root.color
    }
}
