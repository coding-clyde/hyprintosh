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
                subtitle: modelData.width + "×" + modelData.height + " a " + Number(modelData.refreshRate ?? 0).toFixed(0)
                    + " Hz · escala " + modelData.scale + " · posición " + modelData.x + "," + modelData.y
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Brillo: " + Brightness.backendLabel
            subtitle: Brightness.note !== "" ? Brightness.note : (Math.round(Brightness.value * 100) + " %")
            GlassSlider {
                width: 180
                value: Brightness.value
                onMoved: v => Brightness.setValue(v)
            }
        }

        SettingsRow {
            title: "Forzar atenuación por software"
            subtitle: "Para monitores sin DDC/CI. Oscurece la imagen con una capa; no cambia la retroiluminación."
            GlassSwitch {
                checked: Settings.options.brightnessSoftware
                onToggled: Settings.options.brightnessSoftware = !Settings.options.brightnessSoftware
            }
        }

        SettingsRow {
            title: "Volver a detectar"
            subtitle: "Busca de nuevo el panel o los monitores DDC/CI"
            GlassButton { text: "Detectar"; onClicked: Brightness.redetect() }
        }
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Theme.textSecondary
        text: "La resolución y la escala (solo lectura) se definen en ~/.config/hypr/config/monitors.lua."
    }
}
