import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

// Mission Control: espacios de trabajo reales con sus ventanas. Clic en uno para ir allí.
// No hay miniaturas de las ventanas (haría falta captura de pantalla por ventana): se muestran icono y título.
PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: Panels.current === "missioncontrol" && modelData?.name === Hyprland.focusedMonitor?.name

    WlrLayershell.namespace: "hyprintosh-missioncontrol"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    onVisibleChanged: if (visible) Windows.refresh()

    readonly property var spaces: {
        const ids = new Set();
        for (const w of Hyprland.workspaces.values)
            if (w.id > 0) ids.add(w.id);
        if (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0)
            ids.add(Hyprland.focusedWorkspace.id);
        return Array.from(ids).sort((a, b) => a - b);
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.dark ? "#b3000000" : "#80ffffff"
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Panels.close()
    }
    MouseArea { anchors.fill: parent; onClicked: Panels.close() }

    Row {
        anchors.centerIn: parent
        spacing: 20

        Repeater {
            model: win.spaces

            GlassSurface {
                id: space
                required property int modelData
                readonly property bool current: Hyprland.focusedWorkspace?.id === modelData
                readonly property var wins: Windows.list.filter(w => w.ws === modelData)
                radius: 18
                width: 280
                height: 220

                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    color: "transparent"
                    border.width: space.current ? 2 : 0
                    border.color: Theme.accent
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: { Hypr.dispatch("workspace " + space.modelData); Panels.close(); }
                }

                Label {
                    x: 14
                    y: 10
                    text: "Escritorio " + space.modelData
                    font.bold: true
                }

                Column {
                    x: 14
                    y: 40
                    width: parent.width - 28
                    spacing: 6

                    Label {
                        visible: space.wins.length === 0
                        text: "Sin ventanas"
                        color: Theme.textSecondary
                    }
                    Repeater {
                        model: space.wins.slice(0, 5)
                        Item {
                            id: winRow
                            required property var modelData
                            width: parent.width
                            height: 24

                            AppIcon { id: winIcon; size: 24; name: winRow.modelData.icon; label: winRow.modelData.appName }
                            Label {
                                anchors.left: winIcon.right
                                anchors.leftMargin: 8
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: winRow.modelData.title
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { Windows.activate(winRow.modelData); Panels.close(); }
                            }
                        }
                    }
                }
            }
        }

        GlassSurface {
            radius: 18
            width: 80
            height: 220
            Label { anchors.centerIn: parent; text: "+"; font.pixelSize: 34; color: Theme.textSecondary }
            MouseArea {
                anchors.fill: parent
                onClicked: { Hypr.dispatch("workspace empty"); Panels.close(); }
            }
        }
    }
}
