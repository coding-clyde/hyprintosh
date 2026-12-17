import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Reducir animaciones"
            subtitle: "Quita las transiciones de la shell (Launchpad, Mission Control, paneles). Útil con poca GPU o si te molestan."
            GlassSwitch {
                checked: Settings.options.reduceMotion
                onToggled: Settings.options.reduceMotion = !Settings.options.reduceMotion
            }
        }

        SettingsRow {
            title: "Mostrar porcentaje de batería"
            subtitle: "Muestra el número junto al icono de batería de la barra de menús."
            GlassSwitch {
                checked: Settings.options.batteryPercent
                onToggled: Settings.options.batteryPercent = !Settings.options.batteryPercent
            }
        }

        SettingsRow {
            title: "Mostrar segundos en el reloj"
            subtitle: "El reloj de la barra se actualiza cada segundo. Consume algo más de CPU."
            GlassSwitch {
                checked: Settings.options.clockSeconds
                onToggled: Settings.options.clockSeconds = !Settings.options.clockSeconds
            }
        }

        SettingsRow {
            title: "Tamaño de texto en Notas"
            Label { text: Settings.options.notesFontSize + " px" }
            GlassSlider {
                from: 11
                to: 24
                value: Settings.options.notesFontSize
                onMoved: v => Settings.options.notesFontSize = Math.round(v)
            }
        }
    }
}
