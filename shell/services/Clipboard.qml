pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Historial del portapapeles con cliphist + wl-clipboard. Lo copiado se guarda en disco
// (cache de cliphist), incluidas contraseñas: se puede pausar y borrar desde el panel.
Singleton {
    id: root

    property var items: []        // [{ id, preview }]
    readonly property bool available: System.tools["cliphist"] === true
        && System.tools["wl-paste"] === true && System.tools["wl-copy"] === true
    readonly property bool watching: available && Settings.options.clipboardHistory

    function refresh() { if (available) list.running = true }

    function copy(item) {
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", item.id]);
    }

    function wipe() {
        Quickshell.execDetached(["cliphist", "wipe"]);
        items = [];
    }

    onWatchingChanged: {
        textWatch.running = watching;
        imageWatch.running = watching;
    }

    // Si un vigilante muere, se reinicia a los 3 s.
    Timer {
        id: restart
        interval: 3000
        onTriggered: {
            textWatch.running = root.watching;
            imageWatch.running = root.watching;
        }
    }

    Process {
        id: textWatch
        command: ["wl-paste", "--type", "text", "--watch", "cliphist", "store"]
        onExited: if (root.watching) restart.start()
    }

    Process {
        id: imageWatch
        command: ["wl-paste", "--type", "image", "--watch", "cliphist", "store"]
        onExited: if (root.watching) restart.start()
    }

    Process {
        id: list
        command: ["sh", "-c", "cliphist list | head -150"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab > 0)
                        out.push({ id: line.slice(0, tab), preview: line.slice(tab + 1) });
                }
                root.items = out;
            }
        }
    }
}
