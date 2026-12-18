import QtQuick
import qs.components
import qs.services
import "remind.js" as Remind

// Panel de recordatorios: entrada en lenguaje natural, pendientes por fecha y agenda de hoy.
PanelCard {
    id: card
    name: "reminders"
    place: "right"
    cardWidth: 380

    property date today: new Date()
    readonly property var preview: input.text.trim() !== "" ? Remind.parse(input.text, today) : null

    function startOfDay(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()); }
    function endOfDay(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 23, 59, 59); }
    function sectionOf(kind) { return Reminders.pending.filter(r => Remind.bucket(r, today) === kind).slice(0, 12); }
    readonly property var overdue: sectionOf("overdue")
    readonly property var todayItems: sectionOf("today")
    readonly property var upcoming: Reminders.pending.filter(r => {
        if (Remind.bucket(r, today) !== "upcoming") return false;
        const e = Remind.effectiveTime(r);
        return e && e.getTime() <= today.getTime() + 7 * 86400000;
    }).slice(0, 12)
    readonly property var agenda: CalendarEvents.agendaFor(startOfDay(today), endOfDay(today))

    onVisibleChanged: if (visible) { today = new Date(); CalendarEvents.refresh(); input.text = ""; input.focusInput(); }

    function addNow() {
        if (!preview || !preview.ok) return;
        const p = Reminders.addText(input.text);
        if (p.ok) input.text = "";
    }

    Label { text: "Recordatorios"; font.bold: true; font.pixelSize: 16 }

    GlassField {
        id: input
        width: parent.width
        placeholder: "Ej.: mañana a las 9 llamar a Ana"
        onAccepted: card.addNow()
        onEscaped: Panels.close()
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        color: Theme.textSecondary
        font.pixelSize: 12
        visible: card.preview !== null
        text: card.preview === null ? ""
            : (card.preview.ok ? "→ " + card.preview.title + " · " + card.preview.summary : "Escribe qué recordar")
              + (card.preview && card.preview.warnings.length ? "  (" + card.preview.warnings.join("; ") + ")" : "")
    }

    GlassButton {
        text: "Añadir"
        enabled: card.preview !== null && card.preview.ok
        onClicked: card.addNow()
    }

    Label { visible: Reminders.notice !== ""; width: parent.width; wrapMode: Text.Wrap; color: Theme.textSecondary; text: Reminders.notice }

    // Filas de recordatorio: título, cuándo, y acciones.
    component ReminderRow: Column {
        required property var modelData
        width: card.width - 28
        spacing: 2
        Row {
            width: parent.width
            spacing: 6
            Label {
                width: parent.width - actions.width - 6
                elide: Text.ElideRight
                font.bold: modelData.priority === 2
                text: modelData.title
            }
            Row {
                id: actions
                spacing: 4
                GlassButton { text: "✓"; onClicked: Reminders.complete(modelData.id) }
                GlassButton { text: Reminders.options.snoozeMinutes + "'"; onClicked: Reminders.snooze(modelData.id) }
                GlassButton { text: "×"; onClicked: Reminders.remove(modelData.id) }
            }
        }
        Label {
            color: Theme.textSecondary
            font.pixelSize: 11
            text: Remind.formatDue(Remind.effectiveTime(modelData), card.today)
                + (modelData.repeat ? " · " + Remind.describeRepeat(modelData.repeat) : "")
                + (modelData.priority === 2 ? " · prioridad alta" : "")
        }
    }

    Label { visible: card.overdue.length > 0; text: "Vencidos"; color: Theme.textSecondary; font.pixelSize: 11 }
    Repeater { model: card.overdue; delegate: ReminderRow {} }
    Label { visible: card.todayItems.length > 0; text: "Hoy"; color: Theme.textSecondary; font.pixelSize: 11 }
    Repeater { model: card.todayItems; delegate: ReminderRow {} }
    Label { visible: card.upcoming.length > 0; text: "Próximos 7 días"; color: Theme.textSecondary; font.pixelSize: 11 }
    Repeater { model: card.upcoming; delegate: ReminderRow {} }
    Label {
        visible: Reminders.pending.length === 0
        width: parent.width
        color: Theme.textSecondary
        text: "No tienes recordatorios pendientes."
    }

    Label { text: "Agenda de hoy"; font.bold: true; font.pixelSize: 13; visible: card.agenda.length > 0 }
    Repeater {
        model: card.agenda
        delegate: Row {
            required property var modelData
            width: card.width - 28
            spacing: 8
            Label {
                width: 48
                font.pixelSize: 12
                color: Theme.textSecondary
                text: modelData.allDay ? "todo el día" : Qt.formatTime(modelData.start, "HH:mm")
            }
            Label { width: parent.width - 56; elide: Text.ElideRight; text: modelData.summary }
        }
    }
    Label { visible: card.agenda.length === 0; color: Theme.textSecondary; text: "Sin eventos hoy."; font.pixelSize: 12 }
}
