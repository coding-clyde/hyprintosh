import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: Switcher.open && modelData?.name === Hyprland.focusedMonitor?.name

    WlrLayershell.namespace: "hyprintosh-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { Switcher.confirm(); event.accepted = true; }
            else if (event.key === Qt.Key_Escape) { Switcher.cancel(); event.accepted = true; }
            else if (event.key === Qt.Key_Right) { Switcher.next(); event.accepted = true; }
            else if (event.key === Qt.Key_Left) { Switcher.previous(); event.accepted = true; }
        }
        // Al soltar Alt o Super se confirma la selección, como en macOS con Cmd+Tab.
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt || event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R
                || event.key === Qt.Key_Meta) {
                Switcher.confirm();
                event.accepted = true;
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: Switcher.cancel() }

    GlassSurface {
        anchors.centerIn: parent
        radius: 24
        width: row.width + 40
        height: 150

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10

            Repeater {
                model: Switcher.items
                Item {
                    required property var modelData
                    required property int index
                    width: 96
                    height: 116

                    Rectangle {
                        anchors.fill: parent
                        radius: 16
                        color: Switcher.index === parent.index ? Theme.highlight : "transparent"
                        border.color: Switcher.index === parent.index ? Theme.glassBorder : "transparent"
                    }
                    AppIcon {
                        id: icon
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 10
                        size: 64
                        name: parent.modelData.icon
                        label: parent.modelData.appName
                    }
                    Label {
                        anchors { top: icon.bottom; topMargin: 6; left: parent.left; right: parent.right; margins: 6 }
                        text: parent.modelData.title
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        font.pixelSize: 11
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { Switcher.index = parent.index; Switcher.confirm(); }
                    }
                }
            }
        }
    }
}
