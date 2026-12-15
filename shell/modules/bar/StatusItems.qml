import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import qs.components
import qs.services

// Estado real del sistema: red, Bluetooth, audio y batería.
Row {
    spacing: 14

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var battery: UPower.displayDevice

    Label {
        visible: Network.connection !== ""
        text: (Network.wifi ? "Wi-Fi " : "Red ") + Network.connection
    }

    Label {
        readonly property var adapter: Bluetooth.defaultAdapter
        visible: adapter !== null
        text: adapter && adapter.enabled ? "Bluetooth" : "Bluetooth apagado"
        opacity: adapter && adapter.enabled ? 1 : 0.5
    }

    Label {
        visible: sink !== null && sink.audio !== null
        text: sink && sink.audio
              ? (sink.audio.muted ? "Silencio" : "Vol " + Math.round(sink.audio.volume * 100) + "%")
              : ""
    }

    Label {
        visible: battery !== null && battery.isPresent
        text: battery ? Math.round(battery.percentage * 100) + "%" : ""
    }
}
