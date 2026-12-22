import QtQuick
import qs.components
import qs.services

// Fila de ajuste: título y descripción a la izquierda, control a la derecha.
Rectangle {
    id: root
    property string title
    property string subtitle
    default property alias content: slot.data

    width: parent ? parent.width : 400
    height: Math.max(42, texts.implicitHeight + 16)
    color: Theme.card

    // La línea entre filas (el fondo de SettingsGroup) queda metida 10 px por cada lado.
    Rectangle { y: -1; width: 10; height: 1; color: Theme.card }
    Rectangle { y: -1; x: parent.width - width; width: 10; height: 1; color: Theme.card }

    Column {
        id: texts
        anchors {
            left: parent.left
            right: slot.left
            leftMargin: 10
            rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            text: root.title
            elide: Text.ElideRight
        }
        Label {
            visible: root.subtitle !== ""
            width: parent.width
            text: root.subtitle
            font.pixelSize: 11
            color: Theme.textSecondary
            wrapMode: Text.Wrap
        }
    }

    Row {
        id: slot
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        spacing: 8
    }
}
