import QtQuick
import qs.components
import qs.services

// Cápsula de la barra de herramientas (kit macOS 27): alto 36 (XL) o 24 (Medium), radio de cápsula,
// relleno y borde del kit y un brillo fino arriba. Los hijos se colocan en fila dentro de `content`.
Rectangle {
    id: root
    property int controlSize: Theme.controlXL
    default property alias content: row.data

    implicitWidth: row.implicitWidth + 8
    implicitHeight: controlSize
    radius: Theme.radiusCapsule
    color: Theme.capsuleFill
    border.width: 1
    border.color: Theme.capsuleEdge

    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 1; leftMargin: root.height * 0.45; rightMargin: root.height * 0.45 }
        height: 1
        color: Theme.rimBright
        opacity: 0.5
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 0
    }
}
