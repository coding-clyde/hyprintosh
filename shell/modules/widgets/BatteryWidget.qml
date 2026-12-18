import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.services

// Nivel y estado de la batería (UPower).
Column {
    id: root
    property var instance: null
    readonly property var battery: UPower.displayDevice
    width: parent ? parent.width : 200
    spacing: 6

    Label { text: "Batería"; font.bold: true; font.pixelSize: 13 }
    Label {
        visible: root.battery === null || !root.battery.isPresent
        color: Theme.textSecondary
        text: "Sin batería"
    }
    Label {
        visible: root.battery !== null && root.battery.isPresent
        font.pixelSize: 28
        font.weight: Font.Light
        text: root.battery ? Math.round(root.battery.percentage * 100) + " %" : ""
    }
    GlassSlider {
        visible: root.battery !== null && root.battery.isPresent
        width: parent.width
        value: root.battery ? root.battery.percentage : 0
        enabled: false
    }
    Label {
        visible: root.battery !== null && root.battery.isPresent
        color: Theme.textSecondary
        font.pixelSize: 11
        text: root.battery && root.battery.state === UPowerDeviceState.Charging ? "Cargando" : "Usando batería"
    }
}
