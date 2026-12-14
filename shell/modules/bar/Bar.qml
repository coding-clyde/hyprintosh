import Quickshell
import QtQuick
import qs.services

// Barra provisional: solo comprueba arranque, monitores y ajustes (fase 1).
PanelWindow {
    property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Settings.options.barHeight
    color: "#1e1e1e"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors {
            left: parent.left
            leftMargin: 14
            verticalCenter: parent.verticalCenter
        }
        text: "Hyprintosh"
        color: "white"
        font.bold: true
    }

    Text {
        anchors {
            right: parent.right
            rightMargin: 14
            verticalCenter: parent.verticalCenter
        }
        text: Qt.formatDateTime(clock.date, Settings.options.clockFormat)
        color: "white"
    }
}
