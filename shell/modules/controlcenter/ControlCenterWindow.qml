import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: ControlCenter.open && modelData?.name === Hyprland.focusedMonitor?.name

    WlrLayershell.namespace: "hyprintosh-controlcenter"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins {
        top: Settings.options.barHeight + 6
        right: 8
    }
    implicitWidth: 340
    implicitHeight: content.implicitHeight + 12
    color: "transparent"

    property bool showOutputs: false

    HyprlandFocusGrab {
        windows: [win]
        active: win.visible
        onCleared: ControlCenter.close()
    }

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var battery: UPower.displayDevice
    readonly property var btConnected: Bluetooth.devices.values.filter(d => d.connected)

    // Sin panel de fondo: cada módulo flota por separado sobre el escritorio.
    Column {
        id: content
        x: 6
        y: 6
        width: parent.width - 12
        spacing: 8

        PopIn { target: content; shown: win.visible; origin: Item.TopRight }

        Row {
            id: top
            width: parent.width
            spacing: 8
            readonly property real half: (width - spacing) / 2
            readonly property real tall: Math.max(links.implicitHeight, media.implicitHeight)

            CCModule {
                id: links
                width: top.half
                height: top.tall
                spacing: 10

                CCRow {
                    width: parent.width
                    title: "Wi-Fi"
                    icon: Network.radio ? "wifi" : "wifi-off"
                    subtitle: !System.tools.nmcli ? "No disponible" : (Network.radio ? (Network.wifi ? Network.connection : "Sin conexión") : "Apagado")
                    active: System.tools.nmcli === true && Network.radio
                    available: System.tools.nmcli === true
                    onToggled: Network.setRadio(!Network.radio)
                }
                CCRow {
                    width: parent.width
                    title: "Bluetooth"
                    icon: "bluetooth"
                    subtitle: !win.adapter ? "No disponible" : (!win.adapter.enabled ? "Apagado"
                              : (win.btConnected.length === 0 ? "Activado" : win.btConnected.map(d => d.name).join(", ")))
                    active: win.adapter !== null && win.adapter.enabled
                    available: win.adapter !== null
                    onToggled: win.adapter.enabled = !win.adapter.enabled
                }
                CCRow {
                    width: parent.width
                    title: "No molestar"
                    icon: "moon"
                    subtitle: Settings.options.dnd ? "Activado" : "Desactivado"
                    active: Settings.options.dnd
                    onToggled: Settings.options.dnd = !Settings.options.dnd
                }
            }

            CCMedia {
                id: media
                width: top.half
                height: top.tall
            }
        }

        CCModule {
            width: parent.width
            pad: 10

            Row {
                id: rounds
                width: parent.width
                readonly property real cell: width / 4

                CCRound {
                    width: rounds.cell
                    title: "Modo oscuro"
                    icon: "appearance"
                    active: Theme.dark
                    onToggled: Theme.setDark(!Theme.dark)
                }
                CCRound {
                    width: rounds.cell
                    title: "Luz nocturna"
                    icon: "sun"
                    active: System.nightLight
                    available: System.tools.hyprsunset === true
                    onToggled: System.nightLight = !System.nightLight
                }
                CCRound {
                    width: rounds.cell
                    title: "Stage Manager"
                    icon: "grid"
                    active: Settings.options.stageManager
                    onToggled: Stage.toggle()
                }
                CCRound {
                    width: rounds.cell
                    title: "Captura"
                    icon: "camera"
                    onToggled: Panels.toggle("screenshot")
                }
            }
        }

        CCModule {
            visible: Brightness.backend !== "none"
            width: parent.width

            Label { text: "Pantalla"; font.bold: true; font.pixelSize: 12 }
            CCSlider {
                width: parent.width
                icon: "sun"
                value: Brightness.value
                onMoved: v => Brightness.setValue(v)
            }
            Label {
                text: Brightness.backendLabel + (Brightness.note !== "" ? " · " + Brightness.note : "")
                font.pixelSize: 10
                color: Theme.textSecondary
                width: parent.width
                elide: Text.ElideRight
            }
        }

        CCModule {
            width: parent.width

            Label { text: "Sonido"; font.bold: true; font.pixelSize: 12 }
            CCSlider {
                readonly property var audio: Audio.sink ? Audio.sink.audio : null
                width: parent.width
                visible: audio !== null
                icon: !audio || audio.muted || audio.volume === 0 ? "volume-mute" : (audio.volume < 0.5 ? "volume-low" : "volume-high")
                value: audio ? audio.volume : 0
                onMoved: v => { if (audio) audio.volume = v; }
            }
            Label {
                visible: Audio.sink === null
                text: "No hay salida de audio"
                color: Theme.textSecondary
                font.pixelSize: 11
            }
            Label {
                visible: Audio.sink !== null
                width: parent.width
                elide: Text.ElideRight
                text: "Salida: " + Audio.label(Audio.sink) + (win.showOutputs ? "  ▴" : "  ▾")
                font.pixelSize: 11
                color: Theme.textSecondary
                TapHandler { onTapped: win.showOutputs = !win.showOutputs }
            }
            Repeater {
                model: win.showOutputs ? Audio.sinks : []
                delegate: Rectangle {
                    required property var modelData
                    width: parent ? parent.width : 0
                    height: 26
                    radius: 8
                    color: modelData === Audio.sink ? Theme.accent : "transparent"
                    Label {
                        anchors { left: parent.left; right: parent.right; margins: 8; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: Audio.label(modelData)
                        color: modelData === Audio.sink ? "white" : Theme.text
                    }
                    TapHandler {
                        onTapped: {
                            Pipewire.preferredDefaultAudioSink = modelData;
                            win.showOutputs = false;
                        }
                    }
                }
            }
        }

        CCModule {
            id: mic
            readonly property var audio: Audio.source ? Audio.source.audio : null
            visible: audio !== null
            width: parent.width

            Label {
                text: "Micrófono" + (mic.audio && mic.audio.muted ? " (silenciado)" : "")
                font.bold: true
                font.pixelSize: 12
                TapHandler { onTapped: { if (mic.audio) mic.audio.muted = !mic.audio.muted; } }
            }
            CCSlider {
                width: parent.width
                icon: "mic"
                value: mic.audio ? mic.audio.volume : 0
                onMoved: v => { if (mic.audio) mic.audio.volume = v; }
            }
        }

        // Batería, móvil (KDE Connect) y dispositivos Bluetooth.
        CCModule {
            id: info
            readonly property bool hasBattery: win.battery !== null && win.battery.isPresent
            readonly property var phones: KdeConnect.devices.filter(d => d.paired && d.reachable)
            visible: hasBattery || phones.length > 0 || win.btConnected.length > 0
            width: parent.width
            spacing: 4

            Label {
                visible: info.hasBattery
                text: info.hasBattery
                    ? "Batería " + Math.round(win.battery.percentage * 100) + "%"
                      + (win.battery.state === UPowerDeviceState.Charging ? " · cargando" : "")
                    : ""
            }
            Label { visible: info.phones.length > 0; text: "Móvil"; font.bold: true; font.pixelSize: 12 }
            Repeater {
                model: info.phones
                delegate: Label {
                    required property var modelData
                    text: modelData.name + (modelData.battery >= 0 ? " · " + modelData.battery + " %" + (modelData.charging ? " ⚡" : "") : "")
                    color: Theme.textSecondary
                }
            }
            Label { visible: win.btConnected.length > 0; text: "Dispositivos conectados"; font.bold: true; font.pixelSize: 12 }
            Repeater {
                model: win.btConnected
                delegate: Label {
                    required property var modelData
                    text: modelData.name
                    color: Theme.textSecondary
                }
            }
        }
    }
}
