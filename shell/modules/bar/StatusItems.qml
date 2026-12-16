import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import qs.components
import qs.services

// Estado real del sistema, solo con iconos: red, Bluetooth, audio y batería.
Row {
    spacing: 10

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var battery: UPower.displayDevice
    readonly property var adapter: Bluetooth.defaultAdapter

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Network.radio || Network.connection !== ""
        name: Network.wifi ? "wifi" : (Network.connection !== "" ? "ethernet" : "wifi-off")
        opacity: Network.connection !== "" ? 1 : 0.5
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: adapter !== null
        name: "bluetooth"
        opacity: adapter && adapter.enabled ? 1 : 0.4
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: sink !== null && sink.audio !== null
        name: !sink || !sink.audio || sink.audio.muted || sink.audio.volume === 0 ? "volume-mute"
              : (sink.audio.volume < 0.5 ? "volume-low" : "volume-high")
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        visible: battery !== null && battery.isPresent
        spacing: 4
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: battery ? Math.round(battery.percentage * 100) + "%" : ""
            font.pixelSize: 12
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: battery && battery.state === 1 ? "battery-charging" : "battery"
            size: 18
        }
    }
}
