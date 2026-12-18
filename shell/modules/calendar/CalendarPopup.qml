import QtQuick
import qs.components
import qs.services
import "cal.js" as Cal
import "remind.js" as Remind

PanelCard {
    id: card
    name: "calendar"
    cardWidth: 300

    property int year: new Date().getFullYear()
    property int month: new Date().getMonth()
    readonly property var days: Cal.monthGrid(year, month)
    readonly property var names: ["L", "M", "X", "J", "V", "S", "D"]

    // Días del mes con eventos de calendario o recordatorios (incluidas sus repeticiones).
    readonly property var marks: {
        const from = new Date(card.year, card.month, 1, 0, 0, 0);
        const to = new Date(card.year, card.month + 1, 0, 23, 59, 59);
        const out = CalendarEvents.daysWith(from, to);
        for (const r of Reminders.pending) {
            for (const t of Remind.occurrences(r, from, to, 60)) out[Qt.formatDate(t, "yyyy-MM-dd")] = true;
        }
        return out;
    }

    onVisibleChanged: if (visible) { year = new Date().getFullYear(); month = new Date().getMonth(); }

    function shift(delta) {
        const d = new Date(year, month + delta, 1);
        year = d.getFullYear();
        month = d.getMonth();
    }

    Row {
        width: parent.width
        Label {
            width: parent.width - 60
            text: new Date(card.year, card.month, 1).toLocaleDateString(Qt.locale(), "MMMM yyyy")
            font.bold: true
            font.pixelSize: 16
            font.capitalization: Font.Capitalize
        }
        Label { text: "‹"; font.pixelSize: 18; width: 30; MouseArea { anchors.fill: parent; onClicked: card.shift(-1) } }
        Label { text: "›"; font.pixelSize: 18; width: 30; MouseArea { anchors.fill: parent; onClicked: card.shift(1) } }
    }

    Grid {
        columns: 7
        width: parent.width

        Repeater {
            model: card.names
            Label {
                required property string modelData
                width: card.cardWidth / 7 - 4
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: Theme.textSecondary
                font.pixelSize: 11
            }
        }

        Repeater {
            model: card.days
            Item {
                required property var modelData
                width: (card.cardWidth - 28) / 7
                height: 30
                readonly property bool today: Cal.sameDay(modelData.d, new Date())
                readonly property bool marked: card.marks[Qt.formatDate(modelData.d, "yyyy-MM-dd")] === true
                Rectangle {
                    visible: parent.marked
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    width: 4
                    height: 4
                    radius: 2
                    color: parent.today ? "white" : Theme.accent
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 26
                    height: 26
                    radius: 13
                    color: parent.today ? Theme.accent : "transparent"
                }
                Label {
                    anchors.centerIn: parent
                    text: parent.modelData.day
                    color: parent.today ? "white" : (parent.modelData.inMonth ? Theme.text : Theme.textSecondary)
                    opacity: parent.modelData.inMonth ? 1 : 0.5
                }
            }
        }
    }
}
