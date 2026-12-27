import QtQuick
import qs.components
import qs.services

// Módulo suelto del Centro de control: cada uno es su propia pieza de cristal, como en macOS.
// Los hijos se apilan en columna.
GlassSurface {
    id: root

    default property alias content: column.data
    property alias spacing: column.spacing
    property int pad: 12

    radius: 22
    implicitHeight: column.implicitHeight + pad * 2

    Column {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: root.pad
        }
        spacing: 8
    }
}
