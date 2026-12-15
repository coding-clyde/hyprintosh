import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.components
import qs.services

// Botón de la barra con menú desplegable.
// Cada entrada: { text, dispatch } o { text, command: [...] } o { separator: true }.
Item {
    id: root

    property string text
    property bool bold: false
    property var entries: []
    property bool open: false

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

    function run(entry) {
        root.open = false;
        if (entry.dispatch)
            Hyprland.dispatch(entry.dispatch);
        else if (entry.command)
            Quickshell.execDetached(entry.command);
    }

    HyprlandFocusGrab {
        windows: [popup]
        active: root.open
        onCleared: root.open = false
    }

    PopupWindow {
        id: popup
        visible: root.open
        anchor.item: root
        anchor.edges: Edges.Bottom | Edges.Left
        anchor.gravity: Edges.Bottom | Edges.Right
        implicitWidth: 230
        implicitHeight: column.implicitHeight + 12
        color: "transparent"

        GlassSurface {
            anchors.fill: parent

            Column {
                id: column
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 6
                }

                Repeater {
                    model: root.entries
                    delegate: Item {
                        required property var modelData
                        width: column.width
                        height: modelData.separator ? 9 : 24

                        Rectangle {
                            visible: modelData.separator === true
                            anchors.centerIn: parent
                            width: parent.width - 12
                            height: 1
                            color: Theme.glassBorder
                        }

                        Rectangle {
                            visible: !modelData.separator
                            anchors.fill: parent
                            radius: 5
                            color: item.hovered ? Theme.accent : "transparent"
                            HoverHandler { id: item }
                            TapHandler { onTapped: root.run(modelData) }

                            Label {
                                anchors {
                                    left: parent.left
                                    leftMargin: 10
                                    verticalCenter: parent.verticalCenter
                                }
                                text: modelData.text ?? ""
                                color: item.hovered ? "white" : Theme.text
                            }
                        }
                    }
                }
            }
        }
    }
}
