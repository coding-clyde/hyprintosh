import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import qs.components
import qs.services

// Estado real del sistema, solo con iconos: red, Bluetooth, audio y batería.
// Red y Bluetooth abren el Centro de control; el volumen silencia al pulsar y cambia con la rueda.
Row {
    spacing: 10

    property color ink: Theme.text

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var battery: UPower.displayDevice
    readonly property var adapter: Bluetooth.defaultAdapter

    component Tap: MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: netIcon.width
        height: netIcon.height
        visible: netIcon.visible
        Icon {
            id: netIcon
            color: ink
            visible: Network.radio || Network.connection !== ""
            name: Network.wifi ? "wifi" : (Network.connection !== "" ? "ethernet" : "wifi-off")
            opacity: Network.connection !== "" ? 1 : 0.5
        }
        Tap { onClicked: ControlCenter.toggle() }
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: btIcon.width
        height: btIcon.height
        visible: btIcon.visible
        Icon {
            id: btIcon
            color: ink
            visible: adapter !== null
            name: "bluetooth"
            opacity: adapter && adapter.enabled ? 1 : 0.4
        }
        Tap { onClicked: ControlCenter.toggle() }
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: volIcon.width
        height: volIcon.height
        visible: volIcon.visible
        Icon {
            id: volIcon
            color: ink
            visible: sink !== null && sink.audio !== null
            name: !sink || !sink.audio || sink.audio.muted || sink.audio.volume === 0 ? "volume-mute"
                  : (sink.audio.volume < 0.5 ? "volume-low" : "volume-high")
        }
        Tap {
            onClicked: Audio.toggleMute()
            onWheel: wheel => Audio.volumeStep(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        visible: battery !== null && battery.isPresent
        spacing: 4
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: Settings.options.batteryPercent
            text: battery ? Math.round(battery.percentage * 100) + "%" : ""
            font.pixelSize: 12
            color: ink
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: battery && battery.state === 1 ? "battery-charging" : "battery"
            size: 18
            color: ink
        }
    }
}
