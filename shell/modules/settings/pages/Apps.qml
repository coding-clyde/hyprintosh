import Quickshell.Io
import Quickshell
import QtQuick
import qs.components
import qs.services

// Quitar o volver a poner las apps de Hyprintosh (lanzadores de Launchpad y Spotlight).
// Usa scripts/hyprintosh-apps.sh, enlazado en ~/.local/bin/hyprintosh-apps.
Column {
    id: page
    spacing: 16

    // Ruta absoluta: el PATH de la sesión no siempre incluye ~/.local/bin.
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/hyprintosh-apps"

    readonly property var apps: [
        { id: "finder", name: "Finder" },
        { id: "notes", name: "Notas" },
        { id: "shortcuts", name: "Atajos" },
        { id: "calc", name: "Calculadora" },
        { id: "clock", name: "Reloj" },
        { id: "emoji", name: "Emoji" },
        { id: "fonts", name: "Fuentes" },
        { id: "disks", name: "Discos" },
        { id: "wallpapers", name: "Fondos" },
        { id: "gallery", name: "Galería" },
        { id: "pdf", name: "Visor" },
        { id: "settings", name: "Ajustes" },
        { id: "activity", name: "Monitor de actividad" }
    ]
    property var installed: ({})

    function refresh() { listProc.running = true }

    Process {
        id: listProc
        running: true
        command: [page.bin, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const line of text.split("\n")) {
                    const m = line.match(/^(instalada|quitada)\s+(\S+)/);
                    if (m) out[m[2]] = m[1] === "instalada";
                }
                page.installed = out;
            }
        }
    }

    Process {
        id: actionProc
        onExited: page.refresh()
    }

    function setInstalled(id, on) {
        actionProc.command = [page.bin, on ? "install" : "remove", id];
        actionProc.running = true;
    }

    SettingsGroup {
        width: parent.width

        Label {
            text: "Apps de Hyprintosh"
            font.bold: true
        }
        Label {
            width: parent.width
            wrapMode: Text.WordWrap
            color: Theme.textSecondary
            text: "Quitar una app la retira de Launchpad y Spotlight. Su lanzador se guarda; nada se borra."
        }
        Repeater {
            model: page.apps
            delegate: SettingsRow {
                required property var modelData
                title: modelData.name
                GlassSwitch {
                    checked: page.installed[modelData.id] === true
                    onToggled: page.setInstalled(modelData.id, !(page.installed[modelData.id] === true))
                }
            }
        }
    }
}
