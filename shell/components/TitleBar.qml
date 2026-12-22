import QtQuick
import qs.components
import qs.services

// Barra unificada de 52 px (kit macOS 27): semáforos, título y arrastre, sin franja aparte.
Item {
    id: root
    property var window
    property string title: window?.title ?? ""
    property string subtitle

    width: parent ? parent.width : 400
    height: Theme.sidebarTop

    DragArea { anchors.fill: parent; window: root.window }
    WindowLights {
        window: root.window
        x: 18
        anchors.verticalCenter: parent.verticalCenter
    }
    Column {
        anchors { left: parent.left; leftMargin: 92; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; elide: Text.ElideRight; text: root.title; font.bold: true }
        Label {
            visible: root.subtitle !== ""
            width: parent.width
            elide: Text.ElideRight
            text: root.subtitle
            font.pixelSize: 11
            color: Theme.textSecondary
        }
    }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Theme.cardSeparator }
}
