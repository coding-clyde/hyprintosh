import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.components
import qs.services

// Menú emergente de cristal. Cada entrada es una de estas:
//   { text, dispatch } | { text, command: [...] } | { text, action: function } | { separator: true }
Item {
    id: root

    property Item anchorItem
    property var entries: []
    property bool open: false
    property int edges: Edges.Bottom | Edges.Left
    property int gravity: Edges.Bottom | Edges.Right

    function run(entry) {
        root.open = false;
        if (entry.action)
            entry.action();
        else if (entry.dispatch)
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
        visible: root.open && root.anchorItem !== null
        anchor.item: root.anchorItem
        anchor.edges: root.edges
        anchor.gravity: root.gravity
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
                            color: rowHover.hovered ? Theme.accent : "transparent"
                            HoverHandler { id: rowHover }
                            TapHandler { onTapped: root.run(modelData) }

                            Label {
                                anchors {
                                    left: parent.left
                                    leftMargin: 10
                                    verticalCenter: parent.verticalCenter
                                }
                                text: modelData.text ?? ""
                                color: rowHover.hovered ? "white" : Theme.text
                            }
                        }
                    }
                }
            }
        }
    }
}
