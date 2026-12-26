import Quickshell.Io
import QtQuick
import qs.components
import qs.services

Column {
    id: page
    spacing: 16

    property var info: ({})

    Process {
        running: true
        command: ["sh", "-c", `
            . /etc/os-release 2>/dev/null
            echo "Sistema=$PRETTY_NAME"
            echo "Núcleo=$(uname -r)"
            echo "Equipo=$(hostname)"
            echo "Procesador=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | xargs)"
            echo "Memoria=$(awk '/MemTotal/ {printf "%.1f GB", $2/1048576}' /proc/meminfo)"
            echo "Gráficos=$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -1 | cut -d: -f3- | xargs)"
            echo "Hyprland=$(hyprctl version 2>/dev/null | head -1)"
            echo "Quickshell=$(qs --version 2>/dev/null | head -1)"
            echo "Tiempo encendido=$(awk '{s=int($1); d=int(s/86400); h=int(s%86400/3600); if (d) printf "%d d ", d; if (h) printf "%d h ", h; printf "%d min", s%3600/60}' /proc/uptime)"`]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0 && line.slice(i + 1).trim() !== "")
                        out.push({ key: line.slice(0, i), value: line.slice(i + 1).trim() });
                }
                page.info = out;
            }
        }
    }

    Label {
        text: "Hyprintosh"
        font.pixelSize: 26
        font.bold: true
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: page.info
            delegate: SettingsRow {
                required property var modelData
                title: modelData.key
                Label {
                    // Un valor largo (GPU, versión de Quickshell) se recorta en vez de tapar el título.
                    width: Math.min(implicitWidth, page.width - 180)
                    elide: Text.ElideRight
                    text: modelData.value
                    color: Theme.textSecondary
                }
            }
        }
    }

    // Utilidades que faltan para las funciones de Hyprintosh (instálalas con scripts/install.sh).
    SettingsGroup {
        width: parent.width
        visible: System.missing.length > 0

        Label {
            text: "Utilidades que faltan"
            font.bold: true
            leftPadding: 10
            topPadding: 8
            bottomPadding: 4
        }
        Repeater {
            model: System.missing
            delegate: SettingsRow {
                required property string modelData
                title: modelData
                subtitle: System.hints[modelData] ?? ""
            }
        }
    }
}
