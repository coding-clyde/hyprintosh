import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Posición en pantalla"
            Choice {
                model: [
                    { value: "left", text: "Izquierda" },
                    { value: "bottom", text: "Abajo" },
                    { value: "right", text: "Derecha" }
                ]
                current: Settings.options.dockPosition
                onPicked: value => Settings.options.dockPosition = value
            }
        }

        SettingsRow {
            title: "Tamaño"
            Label { text: Settings.options.dockSize + " px" }
            GlassSlider {
                from: 32
                to: 96
                value: Settings.options.dockSize
                onMoved: v => Settings.options.dockSize = Math.round(v)
            }
        }

        SettingsRow {
            title: "Ampliación"
            subtitle: "Al pasar el ratón. 1,0 la desactiva."
            Label { text: Settings.options.dockZoom.toFixed(1) + "×" }
            GlassSlider {
                from: 1
                to: 2.2
                value: Settings.options.dockZoom
                onMoved: v => Settings.options.dockZoom = Math.round(v * 10) / 10
            }
        }

        SettingsRow {
            title: "Ocultar automáticamente"
            GlassSwitch {
                checked: Settings.options.dockAutoHide
                onToggled: Settings.options.dockAutoHide = !Settings.options.dockAutoHide
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Mostrar archivos en el escritorio"
            subtitle: "Se muestra el contenido real de tu carpeta Escritorio."
            GlassSwitch {
                checked: Settings.options.desktopIcons
                onToggled: Settings.options.desktopIcons = !Settings.options.desktopIcons
            }
        }

        SettingsRow {
            title: "Tamaño de los iconos"
            Label { text: Settings.options.desktopIconSize + " px" }
            GlassSlider {
                from: 40
                to: 128
                value: Settings.options.desktopIconSize
                onMoved: v => Settings.options.desktopIconSize = Math.round(v / 8) * 8
            }
        }

        SettingsRow {
            title: "Ordenar por"
            subtitle: "Solo afecta a los iconos que no has colocado a mano."
            Choice {
                model: [
                    { value: "name", text: "Nombre" },
                    { value: "kind", text: "Tipo" },
                    { value: "date", text: "Fecha" }
                ]
                current: Settings.options.desktopSort
                onPicked: value => Settings.options.desktopSort = value
            }
        }

        SettingsRow {
            title: "Colocación de los iconos"
            GlassButton {
                text: "Reordenar todos"
                onClicked: Desktop.resetPositions()
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Mostrar ventanas minimizadas"
            subtitle: "Sección del Dock con una tarjeta por ventana minimizada."
            GlassSwitch {
                checked: Settings.options.dockShowMinimized
                onToggled: Settings.options.dockShowMinimized = !Settings.options.dockShowMinimized
            }
        }

        SettingsRow {
            title: "Aplicaciones ancladas"
            subtitle: Settings.options.dockPinned.length + " en el Dock. Se anclan y quitan con clic derecho sobre su icono."
            GlassButton {
                text: "Restablecer"
                onClicked: {
                    Settings.options.dockInit = false;
                    DockPins.ensureDefaults();
                }
            }
        }
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: [{ key: "tl", title: "Esquina superior izquierda" }, { key: "tr", title: "Esquina superior derecha" },
                    { key: "bl", title: "Esquina inferior izquierda" }, { key: "br", title: "Esquina inferior derecha" }]
            delegate: SettingsRow {
                required property var modelData
                title: modelData.title
                subtitle: "Al quedarse el puntero un momento en la esquina."
                GlassButton {
                    text: CornerActions.label(Settings.options.hotCorners[modelData.key] ?? "")
                    onClicked: {
                        const list = CornerActions.actions;
                        const cur = Settings.options.hotCorners[modelData.key] ?? "";
                        const next = list[(list.findIndex(a => a.value === cur) + 1) % list.length].value;
                        const hc = Object.assign({ tl: "", tr: "", bl: "", br: "" }, Settings.options.hotCorners);
                        hc[modelData.key] = next;
                        Settings.options.hotCorners = hc;
                    }
                }
            }
        }
    }
}
