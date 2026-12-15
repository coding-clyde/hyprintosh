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
}
