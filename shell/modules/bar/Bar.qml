import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

// Barra provisional hasta la fase 3.
PanelWindow {
    property var modelData
    screen: modelData

    WlrLayershell.namespace: "hyprintosh-bar"
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Settings.options.barHeight
    color: "transparent"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    GlassSurface {
        anchors.fill: parent
        radius: 0

        Label {
            anchors {
                left: parent.left
                leftMargin: Theme.spacing
                verticalCenter: parent.verticalCenter
            }
            text: "Hyprintosh"
            font.bold: true
        }

        Label {
            anchors {
                right: parent.right
                rightMargin: Theme.spacing
                verticalCenter: parent.verticalCenter
            }
            text: Qt.formatDateTime(clock.date, Settings.options.clockFormat)
        }
    }
}
