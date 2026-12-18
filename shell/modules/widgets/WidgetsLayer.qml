import QtQuick
import qs.components
import qs.services
import "../calendar/cal.js" as Cal

// Widgets del escritorio: reloj, calendario, multimedia y sistema (originales) más los personalizados.
Item {
    id: root

    SystemClock { id: clock; precision: SystemClock.Minutes }

    DesktopWidget {
        widgetId: "clock"
        defaultX: 60
        defaultY: 100
        Label { text: Qt.formatDateTime(clock.date, "HH:mm"); font.pixelSize: 54; font.weight: Font.Light }
        Label { text: Qt.formatDateTime(clock.date, "dddd d 'de' MMMM"); color: Theme.textSecondary }
    }

    DesktopWidget {
        widgetId: "calendar"
        defaultX: 60
        defaultY: 300
        readonly property var days: Cal.monthGrid(clock.date.getFullYear(), clock.date.getMonth())
        Label { text: Qt.formatDateTime(clock.date, "MMMM yyyy"); font.bold: true; font.capitalization: Font.Capitalize }
        Grid {
            columns: 7
            Repeater {
                model: ["L", "M", "X", "J", "V", "S", "D"]
                Label { required property string modelData; width: 30; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.textSecondary; font.pixelSize: 10 }
            }
            Repeater {
                model: parent.parent.parent.days
                Item {
                    required property var modelData
                    width: 30; height: 24
                    readonly property bool today: Cal.sameDay(modelData.d, clock.date)
                    Rectangle { anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: parent.today ? Theme.accent : "transparent" }
                    Label {
                        anchors.centerIn: parent
                        text: parent.modelData.day
                        font.pixelSize: 11
                        color: parent.today ? "white" : Theme.text
                        opacity: parent.modelData.inMonth ? 1 : 0.35
                    }
                }
            }
        }
    }

    DesktopWidget {
        widgetId: "media"
        defaultX: 340
        defaultY: 100
        width: 280
        Label { text: Media.player ? "Reproduciendo" : "Multimedia"; color: Theme.textSecondary; font.pixelSize: 11 }
        Label { width: parent.width; elide: Text.ElideRight; font.bold: true; text: Media.player ? (Media.player.trackTitle || "Sin título") : "Nada en reproducción" }
        Label { visible: Media.player !== null; width: parent.width; elide: Text.ElideRight; color: Theme.textSecondary; text: Media.player ? Media.player.trackArtist : "" }
        Row {
            visible: Media.player !== null
            spacing: 12
            GlassButton { text: "⏮"; onClicked: Media.previous() }
            GlassButton { text: Media.player && Media.player.isPlaying ? "⏸" : "▶"; onClicked: Media.toggle() }
            GlassButton { text: "⏭"; onClicked: Media.next() }
        }
    }

    DesktopWidget {
        widgetId: "system"
        defaultX: 340
        defaultY: 260
        width: 280
        onVisibleChanged: SysStats.active = visible
        Component.onCompleted: SysStats.active = visible
        Label { text: "CPU  " + Math.round(SysStats.cpu * 100) + " %" }
        GlassSlider { width: parent.width; value: SysStats.cpu; enabled: false }
        Label { text: "Memoria  " + SysStats.memUsed.toFixed(1) + " / " + SysStats.memTotal.toFixed(1) + " GiB" }
        GlassSlider { width: parent.width; value: SysStats.memTotal > 0 ? SysStats.memUsed / SysStats.memTotal : 0; enabled: false }
    }

    // Widgets personalizados (widgets.json): se añaden o quitan desde Ajustes > Widgets.
    Repeater {
        model: WidgetStore.instances
        delegate: WidgetFrame {
            required property var modelData
            instance: modelData
        }
    }
}
