import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Gestor de fondos: una galería de la carpeta elegida. Un clic asigna la imagen al destino
// seleccionado (todos los monitores, un monitor concreto, o mañana/tarde/noche/claro/oscuro).
FloatingWindow {
    id: win
    title: "Fondos"
    visible: AppWindows.wallpapersOpen
    color: Theme.windowColor
    implicitWidth: 760
    implicitHeight: 592
    onVisibleChanged: {
        if (visible) scan.running = true;
        else AppWindows.wallpapersOpen = false;
    }

    readonly property string folder: Settings.options.wallpaperFolder !== ""
        ? Settings.options.wallpaperFolder : Files.picturesDir
    property var files: []
    property string target: "all"

    readonly property var targets: {
        const out = [{ value: "all", text: "Todos" }];
        for (const s of Quickshell.screens)
            out.push({ value: "monitor:" + s.name, text: s.name });
        return out.concat([
            { value: "morning", text: "Mañana" }, { value: "afternoon", text: "Tarde" },
            { value: "night", text: "Noche" }, { value: "light", text: "Modo claro" },
            { value: "dark", text: "Modo oscuro" }
        ]);
    }

    function currentFor(t) {
        if (t === "all") return Settings.options.wallpaper;
        return (Settings.options.wallpaperTargets ?? {})[t] ?? "";
    }

    Process {
        id: scan
        command: ["sh", "-c", 'find "$1" -maxdepth 2 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) 2>/dev/null | sort | head -n 500', "sh", win.folder]
        stdout: StdioCollector {
            onStreamFinished: win.files = text.split("\n").filter(l => l !== "")
        }
    }

    onFolderChanged: if (visible) scan.running = true

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    TitleBar { window: win }

    // Contenido, bajo la barra unificada.
    Item {
        anchors { fill: parent; topMargin: Theme.sidebarTop }

        Column {
            anchors { fill: parent; margins: 16 }
            spacing: 12

            // Destino del fondo (un botón aparte aquí se salía de la ventana).
            Choice {
                model: win.targets
                current: win.target
                onPicked: v => win.target = v
            }

            Row {
                id: folderRow
                width: parent.width
                spacing: 8
                Label { id: folderLabel; anchors.verticalCenter: parent.verticalCenter; text: "Carpeta:"; color: Theme.textSecondary }
                GlassField {
                    width: folderRow.width - folderLabel.width - clearButton.width - 2 * folderRow.spacing
                    text: win.folder
                    onCommitted: value => Settings.options.wallpaperFolder = value.trim().replace(/^~\//, Quickshell.env("HOME") + "/")
                }
                GlassButton {
                    id: clearButton
                    text: "Quitar fondo"
                    onClicked: Wallpapers.clear(win.target)
                }
            }

            GridView {
                width: parent.width
                height: parent.height - 110
                clip: true
                cellWidth: 176
                cellHeight: 110
                model: win.files
                Label {
                    anchors.centerIn: parent
                    visible: win.files.length === 0 && !scan.running
                    text: "No hay imágenes en " + win.folder
                    color: Theme.textSecondary
                }
                delegate: Item {
                    required property string modelData
                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight

                    readonly property bool chosen: win.currentFor(win.target) === modelData

                    Rectangle {
                        anchors { fill: parent; margins: 6 }
                        radius: 10
                        color: "transparent"
                        border.width: chosen ? 3 : 1
                        border.color: chosen ? Theme.accent : Theme.glassBorder
                        clip: true

                        Image {
                            anchors.fill: parent
                            anchors.margins: 2
                            source: Files.toUrl(modelData)
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(340, 220)
                            asynchronous: true
                            smooth: true
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: Wallpapers.assign(win.target, modelData)
                    }
                }
            }
        }
    }

    WindowRim {}
}
