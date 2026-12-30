import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

// Launchpad: todas las aplicaciones instaladas (.desktop) con búsqueda y navegación por teclado.
PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: Panels.current === "launchpad" && modelData?.name === Hyprland.focusedMonitor?.name

    WlrLayershell.namespace: "hyprintosh-launchpad"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var shown: {
        const q = search.text.trim().toLowerCase();
        return q === "" ? apps : apps.filter(e => e.name.toLowerCase().includes(q)
            || (e.genericName || "").toLowerCase().includes(q));
    }

    onVisibleChanged: if (visible) { search.text = ""; grid.currentIndex = 0; search.focusInput(); }

    function launch(e) {
        Panels.close();
        e.execute();
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.dark ? "#99000000" : "#66ffffff"
        opacity: win.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animationMs } }
    }

    MouseArea { anchors.fill: parent; onClicked: Panels.close() }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 60
        width: Math.min(parent.width - 120, 1100)
        height: parent.height - 120
        spacing: 24
        scale: win.visible ? 1 : 1.05
        Behavior on scale { NumberAnimation { duration: Theme.animationMs; easing.type: Easing.OutCubic } }

        GlassField {
            id: search
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            placeholder: "Buscar"
            onEscaped: Panels.close()
            onAccepted: if (win.shown.length > 0) win.launch(win.shown[grid.currentIndex])
            Keys.onDownPressed: grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + grid.columns)
            Keys.onUpPressed: grid.currentIndex = Math.max(0, grid.currentIndex - grid.columns)
            Keys.onLeftPressed: grid.currentIndex = Math.max(0, grid.currentIndex - 1)
            Keys.onRightPressed: grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 1)
        }

        GridView {
            id: grid
            readonly property int columns: Math.max(1, Math.floor(parent.width / cellWidth))
            // Centrada y solo tan grande como los iconos: fuera de ella, pulsar cierra.
            anchors.horizontalCenter: parent.horizontalCenter
            width: columns * cellWidth
            height: Math.min(parent.height - search.height - 24, Math.ceil(count / columns) * cellHeight)
            cellWidth: 130
            cellHeight: 130
            clip: true
            model: win.shown
            currentIndex: 0
            highlightMoveDuration: 0
            highlight: Rectangle { radius: 20; color: Theme.controlFill; border.width: 1; border.color: Theme.separator }

            // Huecos de la última fila: también cierran.
            MouseArea { parent: grid.contentItem; z: -1; width: grid.width; height: grid.contentHeight; onClicked: Panels.close() }

            delegate: Item {
                required property var modelData
                required property int index
                id: cell
                width: grid.cellWidth
                height: grid.cellHeight

                Squish { target: cell; pressed: cellArea.pressed; pressGrow: -0.06; pressFlatten: 0 }

                AppIcon {
                    id: icon
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 12
                    size: 64
                    name: parent.modelData.icon
                    label: parent.modelData.name
                }
                Label {
                    anchors { top: icon.bottom; topMargin: 8; left: parent.left; right: parent.right; margins: 6 }
                    text: parent.modelData.name
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    color: Theme.text
                }
                MouseArea {
                    id: cellArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: grid.currentIndex = parent.index
                    onClicked: win.launch(parent.modelData)
                }
            }
        }
    }
}
