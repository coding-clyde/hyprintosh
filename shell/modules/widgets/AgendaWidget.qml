import QtQuick
import qs.components
import qs.services

// Eventos de hoy de los calendarios .ics y eventos propios.
Column {
    id: root
    property var instance: null
    width: parent ? parent.width : 200
    spacing: 6

    property date now: new Date()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: root.now = new Date() }

    readonly property var todays: CalendarEvents.agendaFor(
        new Date(now.getFullYear(), now.getMonth(), now.getDate()),
        new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59))

    Label { text: "Agenda de hoy"; font.bold: true; font.pixelSize: 13 }
    Label { visible: root.todays.length === 0; color: Theme.textSecondary; text: "Sin eventos hoy" }
    Repeater {
        model: root.todays.slice(0, 8)
        delegate: Row {
            required property var modelData
            width: root.width
            spacing: 8
            Label { width: 52; color: Theme.textSecondary; text: modelData.allDay ? "día" : Qt.formatTime(modelData.start, "HH:mm") }
            Label { width: parent.width - 60; elide: Text.ElideRight; text: modelData.summary }
        }
    }
}
