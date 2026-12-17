import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Modo oscuro"
            subtitle: "También se aplica a las aplicaciones GTK si hay gsettings."
            GlassSwitch {
                checked: Theme.dark
                onToggled: Theme.setDark(!Theme.dark)
            }
        }

        SettingsRow {
            title: "Modo de rendimiento"
            subtitle: "Mantiene el cristal, la transparencia y el desenfoque, pero recalcula el fondo de los controles solo cuando se mueven. Ahorra CPU y GPU."
            GlassSwitch {
                checked: Settings.options.performanceMode
                onToggled: Settings.options.performanceMode = !Settings.options.performanceMode
            }
        }

        SettingsRow {
            title: "Liquid Glass en ventanas"
            subtitle: "Ventanas translúcidas con cristal real (necesita el plugin hyprglass: scripts/install-liquidglass.sh). Si lo desactivas, las ventanas vuelven a ser opacas."
            GlassSwitch {
                checked: Settings.options.liquidGlass
                onToggled: Settings.options.liquidGlass = !Settings.options.liquidGlass
            }
        }

        SettingsRow {
            title: "Fuente"
            subtitle: "SF Pro si la instalas tú (ver docs/fuentes.md); si no, Inter."
            GlassField {
                text: Settings.options.fontFamily
                onCommitted: value => Settings.options.fontFamily = value
            }
        }

        SettingsRow {
            title: "Formato de fecha y hora"
            subtitle: "Formato de Qt, por ejemplo ddd d MMM  HH:mm"
            GlassField {
                text: Settings.options.clockFormat
                onCommitted: value => Settings.options.clockFormat = value
            }
        }

        SettingsRow {
            title: "Altura de la barra de menús"
            Label { text: Settings.options.barHeight + " px" }
            GlassSlider {
                from: 24
                to: 44
                value: Settings.options.barHeight
                onMoved: v => Settings.options.barHeight = Math.round(v)
            }
        }
    }
}
