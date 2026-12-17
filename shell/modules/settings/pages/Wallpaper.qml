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

    property string target: "all"
    readonly property var targets: {
        const t = [{ value: "all", text: "Todos los monitores" }];
        for (const sc of Quickshell.screens) t.push({ value: "monitor:" + sc.name, text: "Monitor " + sc.name });
        return t.concat([{ value: "morning", text: "Mañana (6–12 h)" }, { value: "afternoon", text: "Tarde (12–20 h)" },
            { value: "night", text: "Noche (20–6 h)" }, { value: "light", text: "Con tema claro" }, { value: "dark", text: "Con tema oscuro" }]);
    }
    function current(t) { return t === "all" ? Settings.options.wallpaper : (Settings.options.wallpaperTargets[t] || "") }

    FolderListModel {
        id: images
        folder: "file://" + page.folder
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
        showDirs: false
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Fondo general"
            subtitle: Settings.options.wallpaper !== "" ? Settings.options.wallpaper : "Ninguno (color liso)"
        }

        // Controles debajo del texto: a la derecha el texto quedaba sin ancho.
        Rectangle {
            width: parent.width
            height: targetCol.implicitHeight + 28
            color: Theme.card

            Column {
                id: targetCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 14
                }
                spacing: 8
                Label { text: "Asignar la imagen que pulses a"; width: parent.width; elide: Text.ElideRight }
                Label {
                    text: page.current(page.target) !== "" ? page.current(page.target) : "Sin imagen asignada"
                    width: parent.width
                    font.pixelSize: 11
                    color: Theme.textSecondary
                    wrapMode: Text.WrapAnywhere
                }
                Row {
                    spacing: 6
                    Choice {
                        model: page.targets
                        current: page.target
                        onPicked: value => page.target = value
                    }
                    GlassButton { text: "Quitar"; enabled: page.current(page.target) !== ""; onClicked: Wallpapers.clear(page.target) }
                }
            }
        }

        SettingsRow {
            title: "Cambiar según la hora"
            subtitle: "Usa las imágenes de Mañana, Tarde y Noche. Ahora: " + Wallpapers.slot
            GlassSwitch { checked: Settings.options.wallpaperSchedule; onToggled: Settings.options.wallpaperSchedule = !Settings.options.wallpaperSchedule }
        }

        SettingsRow {
            title: "Seguir el tema claro/oscuro"
            subtitle: "Usa las imágenes «Con tema claro» y «Con tema oscuro»"
            GlassSwitch { checked: Settings.options.wallpaperSyncTheme; onToggled: Settings.options.wallpaperSyncTheme = !Settings.options.wallpaperSyncTheme }
        }

        SettingsRow {
            title: "Tema oscuro de noche"
            subtitle: "Cambia solo a oscuro de 20:00 a 07:00"
            GlassSwitch { checked: Settings.options.autoThemeByTime; onToggled: Settings.options.autoThemeByTime = !Settings.options.autoThemeByTime }
        }

        SettingsRow {
            title: "Fondo animado (vídeo)"
            subtitle: System.tools.mpvpaper === true ? "Se detiene con batería salvo que lo permitas. Consume GPU."
                                                     : "Falta mpvpaper: " + (System.hints.mpvpaper || "")
            Row {
                spacing: 6
                GlassField {
                    width: 200
                    placeholder: "/ruta/al/video.mp4"
                    text: Settings.options.wallpaperVideo
                    onCommitted: value => Settings.options.wallpaperVideo = value.trim()
                }
                GlassSwitch {
                    checked: Settings.options.wallpaperVideoOn
                    onToggled: Settings.options.wallpaperVideoOn = !Settings.options.wallpaperVideoOn
                }
            }
        }

        SettingsRow {
            title: "Animado también con batería"
            GlassSwitch { checked: Settings.options.wallpaperVideoOnBattery; onToggled: Settings.options.wallpaperVideoOnBattery = !Settings.options.wallpaperVideoOnBattery }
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
                border.width: page.current(page.target) === filePath ? 3 : 0
                border.color: Theme.accent

                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(320, 200)
                    source: "file://" + thumb.filePath
                }
                TapHandler { onTapped: Wallpapers.assign(page.target, thumb.filePath) }
            }
        }
    }
}
