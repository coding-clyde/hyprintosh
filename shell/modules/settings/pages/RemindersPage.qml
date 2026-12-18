import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width
        SettingsRow {
            title: "Posponer por defecto"
            subtitle: "Tiempo que se aplaza un aviso con el botón de posponer."
            Choice {
                model: [{ value: 5, text: "5 min" }, { value: 15, text: "15 min" }, { value: 60, text: "1 h" }]
                current: Reminders.options.snoozeMinutes
                onPicked: value => Reminders.options.snoozeMinutes = value
            }
        }
        SettingsRow {
            title: "Sonido al avisar"
            subtitle: "Reproduce el sonido de recordatorio del módulo de sonidos."
            GlassSwitch {
                checked: Reminders.options.sound
                onToggled: Reminders.options.sound = !Reminders.options.sound
            }
        }
        SettingsRow {
            title: "Recordatorios"
            subtitle: Reminders.pending.length + " pendientes de " + Reminders.items.length + " en total"
            GlassButton { text: "Borrar completados"; enabled: Reminders.items.length > Reminders.pending.length; onClicked: Reminders.clearDone() }
        }
    }

    SettingsGroup {
        width: parent.width
        SettingsRow {
            title: "Calendarios .ics"
            subtitle: "Se leen de " + CalendarEvents.dir + " (solo lectura). Eventos cargados: " + CalendarEvents.events.length
            GlassButton { text: "Recargar"; onClicked: CalendarEvents.refresh() }
        }
        Repeater {
            model: CalendarEvents.warnings
            delegate: Label {
                required property var modelData
                width: parent.width
                wrapMode: Text.Wrap
                color: Theme.textSecondary
                font.pixelSize: 12
                text: modelData
            }
        }
        Label {
            visible: CalendarEvents.notice !== ""
            width: parent.width
            wrapMode: Text.Wrap
            color: Theme.textSecondary
            text: CalendarEvents.notice
        }
    }
}
