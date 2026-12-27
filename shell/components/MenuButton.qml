import QtQuick
import qs.components
import qs.services

// Botón de la barra con menú desplegable (ver PopupMenu para el formato de entradas).
Item {
    id: root

    property string text
    property string icon
    property url image          // imagen propia (p. ej. el logo de la distribución)
    property bool bold: false
    property color ink: Theme.text
    property var entries: []
    property alias open: menu.open

    implicitWidth: (icon !== "" || image.toString() !== "" ? 18 : label.implicitWidth) + 16
    height: parent ? parent.height : 24

    Rectangle {
        id: pad
        anchors.fill: parent
        anchors.margins: 2
        radius: Theme.radiusMenuBarItem
        color: root.open || hover.hovered ? Qt.alpha(root.ink, 0.16) : "transparent"
        Behavior on color { ColorAnimation { duration: 90 } }
        Squish { target: pad; pressed: tap.pressed; pressGrow: 0.04; pressFlatten: 0.05 }
    }

    Image {
        visible: root.image.toString() !== ""
        anchors.centerIn: parent
        width: 16
        height: 16
        source: root.image
        sourceSize: Qt.size(32, 32)
        fillMode: Image.PreserveAspectFit
    }

    Icon {
        visible: root.icon !== ""
        anchors.centerIn: parent
        name: root.icon
        size: 16
        color: root.ink
    }

    Label {
        id: label
        visible: root.icon === "" && root.image.toString() === ""
        anchors.centerIn: parent
        text: root.text
        font.bold: root.bold
        color: root.ink
    }

    HoverHandler { id: hover }
    TapHandler { id: tap; onTapped: root.open = !root.open }

    PopupMenu {
        id: menu
        anchorItem: root
        entries: root.entries
    }
}
