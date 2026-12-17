pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Estado de la papelera para el icono del Dock: llena si hay algo dentro.
// Consulta la carpeta de la papelera cada pocos segundos (barato: solo mira si hay una entrada).
QtObject {
    id: root
    property bool full: false

    readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/Trash/files"

    property Timer timer: Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: check.running = true
    }

    property Process check: Process {
        command: ["sh", "-c", 'ls -A -- "$1" 2>/dev/null | head -n 1', "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: root.full = text.trim() !== ""
        }
    }
}
