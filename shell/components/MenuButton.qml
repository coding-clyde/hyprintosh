import QtQuick
import qs.components
import qs.services

// Botón de la barra con menú desplegable (ver PopupMenu para el formato de entradas).
Item {
    id: root

    property string text
    property bool bold: false
    property var entries: []
    property alias open: menu.open

    implicitWidth: label.implicitWidth + 16
    height: parent ? parent.height : 24

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 5
        color: root.open ? Theme.accent : (hover.hovered ? Theme.highlight : "transparent")
    }

    Label {
        id: label
        anchors.centerIn: parent
        text: root.text
        font.bold: root.bold
        color: root.open ? "white" : Theme.text
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.open = !root.open }

    PopupMenu {
        id: menu
        anchorItem: root
        entries: root.entries
    }
}
