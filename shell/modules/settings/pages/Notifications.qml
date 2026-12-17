import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "No molestar"
            subtitle: "Las notificaciones siguen en el historial del Centro de notificaciones, pero no muestran banner."
            GlassSwitch {
                checked: Settings.options.dnd
                onToggled: Settings.options.dnd = !Settings.options.dnd
            }
        }

        SettingsRow {
            title: "Mostrar banners"
            subtitle: "Desactívalo para recibir avisos solo en el Centro de notificaciones."
            GlassSwitch {
                checked: Settings.options.notifyBanners
                onToggled: Settings.options.notifyBanners = !Settings.options.notifyBanners
            }
        }

        SettingsRow {
            title: "Duración de los banners"
            subtitle: "Segundos que permanece un banner si la aplicación no indica otra cosa. Las urgentes no caducan solas."
            Label { text: Settings.options.notifyTimeout + " s" }
            GlassSlider {
                from: 3
                to: 15
                value: Settings.options.notifyTimeout
                onMoved: v => Settings.options.notifyTimeout = Math.round(v)
            }
        }
    }
}
