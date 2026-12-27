import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.components
import qs.services

// Menú emergente de cristal. Cada entrada es una de estas:
//   { text, dispatch } | { text, command: [...] } | { text, action: function }
//   | { text, submenu: [entradas] } | { separator: true }
// `hint` (opcional) muestra el atajo de teclado a la derecha.
// Los submenús se despliegan dentro del mismo menú al pulsarlos.
Item {
    id: root

    property Item anchorItem
    property var entries: []
    property bool open: false
    property int edges: Edges.Bottom | Edges.Left
    property int gravity: Edges.Bottom | Edges.Right
    property real gap: 0       // separación extra hacia el lado por el que se abre (arriba, izquierda o derecha)
    property int expanded: -1

    onOpenChanged: expanded = -1

    // Filas visibles: las entradas y, si hay un submenú desplegado, sus elementos.
    readonly property var rows: {
        const out = [];
        root.entries.forEach((e, i) => {
            out.push({ data: e, depth: 0, index: i });
            if (e.submenu && root.expanded === i)
                for (const c of e.submenu)
                    out.push({ data: c, depth: 1, index: -1 });
        });
        return out;
    }

    function run(entry) {
        root.open = false;
        if (entry.action)
            entry.action();
        else if (entry.dispatch)
            Hypr.dispatch(entry.dispatch);
        else if (entry.command)
            Quickshell.execDetached(entry.command);
    }

    function tap(row) {
        if (row.data.submenu)
            root.expanded = root.expanded === row.index ? -1 : row.index;
        else
            run(row.data);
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
        anchor.margins.top: root.edges === Edges.Top ? -root.gap : 0
        anchor.margins.left: root.edges === Edges.Left ? -root.gap : 0
        anchor.margins.right: root.edges === Edges.Right ? -root.gap : 0
        implicitWidth: 244
        implicitHeight: column.implicitHeight + 10
        color: "transparent"

        GlassSurface {
            id: menuSurface
            anchors.fill: parent
            radius: 12          // medidas del menú grande del kit «macOS 27»
            color: Theme.menuFill

            PopIn { target: menuSurface; shown: popup.visible; from: 0.92; origin: Item.TopLeft }

            Column {
                id: column
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 5
                }

                Repeater {
                    model: root.rows
                    delegate: Item {
                        required property var modelData
                        width: column.width
                        height: modelData.data.separator ? 11 : 24

                        Rectangle {
                            visible: modelData.data.separator === true
                            anchors.centerIn: parent
                            width: parent.width - 14
                            height: 1
                            color: Theme.separator
                        }

                        Rectangle {
                            visible: !modelData.data.separator
                            anchors.fill: parent
                            radius: 8
                            color: rowHover.hovered ? Theme.accent : "transparent"
                            Behavior on color { ColorAnimation { duration: 90 } }
                            HoverHandler { id: rowHover }
                            TapHandler { onTapped: root.tap(modelData) }

                            Label {
                                anchors {
                                    left: parent.left
                                    leftMargin: 7 + modelData.depth * 14
                                    right: parent.right
                                    rightMargin: modelData.data.hint ? 40 : (modelData.data.submenu !== undefined ? 24 : 10)
                                    verticalCenter: parent.verticalCenter
                                }
                                elide: Text.ElideRight
                                text: modelData.data.text ?? ""
                                color: rowHover.hovered ? "white" : Theme.text
                            }

                            Label {
                                visible: text !== ""
                                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                text: modelData.data.hint ?? ""
                                color: rowHover.hovered ? "white" : Theme.textSecondary
                            }

                            Icon {
                                visible: modelData.data.submenu !== undefined
                                anchors {
                                    right: parent.right
                                    rightMargin: 8
                                    verticalCenter: parent.verticalCenter
                                }
                                name: "chevron-right"
                                size: 10
                                rotation: root.expanded === modelData.index ? 90 : 0
                                Behavior on rotation {
                                    enabled: !Settings.options.reduceMotion
                                    SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.1 }
                                }
                                color: rowHover.hovered ? "white" : Theme.textSecondary
                            }
                        }
                    }
                }
            }
        }
    }
}
