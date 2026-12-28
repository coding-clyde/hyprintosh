import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Vista rápida: se abre con Espacio desde Finder (y Escritorio) y se cierra con Espacio o Esc.
FloatingWindow {
    id: win
    visible: AppWindows.quickLookOpen && AppWindows.quickLookFile !== ""
    title: "Vista rápida"
    color: Theme.windowBg
    implicitWidth: 720
    implicitHeight: 612

    readonly property string file: AppWindows.quickLookFile
    readonly property string kind: Files.kind(Files.baseName(file), false)
    property string text: ""
    property real sizeBytes: 0

    onVisibleChanged: if (!visible) AppWindows.quickLookOpen = false
    // La lectura se deja para después: al saltar onFileChanged, `kind` y los comandos aún
    // podían ser los del archivo anterior (salía «0 B» y sin contenido).
    onFileChanged: { text = ""; Qt.callLater(load); }

    function load() {
        info.running = false;
        head.running = false;
        if (file !== "") { info.running = true; if (kind === "text") head.running = true; }
    }

    TitleBar { window: win }

    // Contenido, bajo la barra unificada.
    Item {
        anchors { fill: parent; topMargin: Theme.sidebarTop }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Space || event.key === Qt.Key_Escape) { AppWindows.quickLookOpen = false; event.accepted = true; }
                else if (event.key === Qt.Key_Return) { Files.open(win.file, false); AppWindows.quickLookOpen = false; event.accepted = true; }
            }
        }

        Column {
            anchors { fill: parent; margins: 16 }
            spacing: 10

            Item {
                width: parent.width
                height: parent.height - footer.height - 10

                Image {
                    visible: win.kind === "image"
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    source: win.kind === "image" ? Files.toUrl(win.file) : ""
                }
                Image {
                    visible: win.kind === "pdf" || win.kind === "video"
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    source: win.visible ? Thumbs.get(win.file, win.kind) : ""
                }
                Flickable {
                    visible: win.kind === "text"
                    anchors.fill: parent
                    clip: true
                    contentHeight: body.implicitHeight
                    Text {
                        id: body
                        textFormat: Text.PlainText      // un .html se enseña como código
                        width: parent.width
                        text: win.text
                        color: Theme.text
                        font.family: "monospace"
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                    }
                }
                AppIcon {
                    visible: win.kind === "other" || win.kind === "doc"
                    anchors.centerIn: parent
                    size: 128
                    name: Files.iconFor(win.kind)
                    label: Files.baseName(win.file)
                }
            }

            Column {
                id: footer
                width: parent.width
                Label { text: Files.baseName(win.file); font.bold: true; width: parent.width; elide: Text.ElideMiddle }
                Label { text: Files.humanSize(win.sizeBytes) + "  ·  Intro: abrir  ·  Espacio: cerrar"; color: Theme.textSecondary; font.pixelSize: 11 }
            }
        }

        Process {
            id: info
            command: ["stat", "-c", "%s", win.file]
            stdout: StdioCollector { onStreamFinished: win.sizeBytes = parseInt(text) || 0 }
        }

        Process {
            id: head
            command: ["head", "-c", "20000", win.file]
            stdout: StdioCollector { onStreamFinished: win.text = text }
        }
    }

    WindowRim {}
}
