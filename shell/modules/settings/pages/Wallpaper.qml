import Qt.labs.folderlistmodel
import Quickshell
import QtQuick
import qs.components
import qs.services

Column {
    id: page
    spacing: 16

    readonly property string folder: Settings.options.wallpaperFolder !== ""
        ? Settings.options.wallpaperFolder : Quickshell.env("HOME") + "/Pictures"

    FolderListModel {
        id: images
        folder: "file://" + page.folder
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
        showDirs: false
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Fondo actual"
            subtitle: Settings.options.wallpaper !== "" ? Settings.options.wallpaper : "Ninguno (color liso)"
            GlassButton {
                text: "Quitar"
                enabled: Settings.options.wallpaper !== ""
                onClicked: Settings.options.wallpaper = ""
            }
        }

        SettingsRow {
            title: "Ajuste"
            Choice {
                model: [
                    { value: "fill", text: "Rellenar" },
                    { value: "fit", text: "Ajustar" },
                    { value: "stretch", text: "Estirar" },
                    { value: "center", text: "Centrar" },
                    { value: "tile", text: "Mosaico" }
                ]
                current: Settings.options.wallpaperMode
                onPicked: value => Settings.options.wallpaperMode = value
            }
        }

        SettingsRow {
            title: "Carpeta de imágenes"
            subtitle: "PNG, JPG, WebP o BMP."
            GlassField {
                implicitWidth: 260
                text: page.folder
                onCommitted: value => Settings.options.wallpaperFolder = value.trim()
            }
        }
    }

    Label {
        visible: images.count === 0
        text: "No hay imágenes en " + page.folder
        color: Theme.textSecondary
    }

    Grid {
        width: parent.width
        columns: Math.max(1, Math.floor(width / 170))
        spacing: 10

        Repeater {
            model: images
            delegate: Rectangle {
                id: thumb
                required property string filePath
                required property string fileName
                width: 160
                height: 100
                radius: 8
                clip: true
                color: Theme.card
                border.width: Settings.options.wallpaper === filePath ? 3 : 0
                border.color: Theme.accent

                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(320, 200)
                    source: "file://" + thumb.filePath
                }
                TapHandler { onTapped: Settings.options.wallpaper = thumb.filePath }
            }
        }
    }
}
