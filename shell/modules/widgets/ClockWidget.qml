import QtQuick
import Quickshell
import qs.components
import qs.services

// Reloj con tres estilos: digital (hora grande), fecha (fecha y hora) y minimal.
Column {
    id: root
    property var instance: null
    readonly property string style: instance ? instance.style : "digital"
    width: parent ? parent.width : 200
    spacing: 4

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Label {
        visible: root.style === "digital"
        text: Qt.formatDateTime(clock.date, "HH:mm")
        font.pixelSize: 54
        font.weight: Font.Light
    }
    Label {
        visible: root.style === "fecha"
        width: parent.width
        elide: Text.ElideRight
        text: Qt.formatDateTime(clock.date, "dddd d 'de' MMMM")
        font.bold: true
        font.capitalization: Font.Capitalize
    }
    Label {
        visible: root.style === "fecha"
        text: Qt.formatDateTime(clock.date, "HH:mm")
        font.pixelSize: 30
        font.weight: Font.Light
    }
    Label {
        visible: root.style === "minimal"
        text: Qt.formatDateTime(clock.date, "HH:mm")
        font.pixelSize: 28
        font.bold: true
    }
    Label {
        visible: root.style === "digital"
        text: Qt.formatDateTime(clock.date, "dddd d 'de' MMMM")
        color: Theme.textSecondary
    }
}
