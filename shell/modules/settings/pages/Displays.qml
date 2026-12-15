import Quickshell.Io
import QtQuick
import qs.components
import qs.services

Column {
    id: page
    spacing: 16

    property var monitors: []

    Process {
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.monitors = JSON.parse(text);
                } catch (e) {
                    page.monitors = [];
                }
            }
        }
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: page.monitors
            delegate: SettingsRow {
                required property var modelData
                title: modelData.name + (modelData.description ? " · " + modelData.description : "")
                subtitle: modelData.width + "×" + modelData.height + " a " + modelData.refreshRate.toFixed(0)
                    + " Hz · escala " + modelData.scale + " · posición " + modelData.x + "," + modelData.y
            }
        }
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Theme.textSecondary
        text: "Solo lectura. La resolución y la escala se definen en ~/.config/hypr/config/monitors.lua."
    }
}
