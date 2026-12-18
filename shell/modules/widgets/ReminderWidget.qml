import QtQuick
import qs.components
import qs.services
import "../calendar/remind.js" as Remind

// Próximos recordatorios pendientes, con botón de completar.
Column {
    id: root
    property var instance: null
    width: parent ? parent.width : 200
    spacing: 6

    readonly property var next: Reminders.pending
        .filter(r => Remind.effectiveTime(r) !== null)
        .sort((a, b) => Remind.effectiveTime(a) - Remind.effectiveTime(b))
        .slice(0, 5)

    Label { text: "Recordatorios"; font.bold: true; font.pixelSize: 13 }
    Label { visible: root.next.length === 0; color: Theme.textSecondary; text: "Nada pendiente" }
    Repeater {
        model: root.next
        delegate: Row {
            required property var modelData
            width: root.width
            spacing: 6
            GlassButton { text: "✓"; onClicked: Reminders.complete(modelData.id) }
            Column {
                width: parent.width - 40
                Label { width: parent.width; elide: Text.ElideRight; text: modelData.title }
                Label {
                    width: parent.width
                    elide: Text.ElideRight
                    color: Theme.textSecondary
                    font.pixelSize: 11
                    text: Remind.formatDue(Remind.effectiveTime(modelData))
                }
            }
        }
    }
}
