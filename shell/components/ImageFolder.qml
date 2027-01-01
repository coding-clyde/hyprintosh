import Quickshell.Io
import QtQuick

// Imágenes de una carpeta, con `find`: FolderListModel de Qt no abre carpetas con «#» en el nombre.
Item {
    id: root
    property string folder
    property int depth: 1
    property var files: []
    readonly property bool scanning: scan.running
    property string requested: ""
    visible: false

    function refresh() {
        if (scan.running)
            return;                 // al terminar se compara con la carpeta actual
        requested = folder;
        scan.running = true;
    }
    onFolderChanged: refresh()
    Component.onCompleted: refresh()

    Process {
        id: scan
        command: ["sh", "-c", 'find "$1" -maxdepth "$2" -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.bmp" \\) 2>/dev/null | sort | head -n 500', "sh", root.folder, String(root.depth)]
        stdout: StdioCollector {
            onStreamFinished: root.files = text.split("\n").filter(l => l !== "")
        }
        onExited: Qt.callLater(() => { if (root.requested !== root.folder) root.refresh() })
    }
}
