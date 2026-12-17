import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Reducir transparencia"
            subtitle: "Los paneles y las ventanas dejan de ser translúcidos y usan fondo sólido. Afecta a la legibilidad con poca luz o en pantallas con poco contraste."
            GlassSwitch {
                checked: Settings.options.reduceTransparency
                onToggled: Settings.options.reduceTransparency = !Settings.options.reduceTransparency
            }
        }

        SettingsRow {
            title: "Alto contraste"
            subtitle: "Bordes más marcados en paneles, botones y campos."
            GlassSwitch {
                checked: Settings.options.highContrast
                onToggled: Settings.options.highContrast = !Settings.options.highContrast
            }
        }

        SettingsRow {
            title: "Reducir animaciones"
            subtitle: "También está en Ajustes > General."
            GlassSwitch {
                checked: Settings.options.reduceMotion
                onToggled: Settings.options.reduceMotion = !Settings.options.reduceMotion
            }
        }
    }
}
