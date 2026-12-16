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

    visible: ControlCenter.open && screen.name === Hyprland.focusedMonitor?.name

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
    implicitWidth: 360
    implicitHeight: content.implicitHeight + 28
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

    function volumeIcon(v) { return v }

    GlassSurface {
        anchors.fill: parent
        radius: 18

        Column {
            id: content
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 14
            }
            spacing: 10

            Grid {
                columns: 2
                spacing: 8
                width: parent.width

                ToggleTile {
                    width: (parent.width - 8) / 2
                    title: "Wi-Fi"
                    subtitle: !System.tools.nmcli ? "Falta nmcli" : (Network.radio ? (Network.wifi ? Network.connection : "Sin conexión") : "Apagado")
                    active: Network.radio
                    available: System.tools.nmcli === true
                    onToggled: Network.setRadio(!Network.radio)
                }

                ToggleTile {
                    width: (parent.width - 8) / 2
                    title: "Bluetooth"
                    subtitle: !win.adapter ? "No disponible" : (win.adapter.enabled ? (win.btConnected.length + " conectados") : "Apagado")
                    active: win.adapter !== null && win.adapter.enabled
                    available: win.adapter !== null
                    onToggled: win.adapter.enabled = !win.adapter.enabled
                }

                ToggleTile {
                    width: (parent.width - 8) / 2
                    title: "Modo oscuro"
                    subtitle: Theme.dark ? "Activado" : "Desactivado"
                    active: Theme.dark
                    onToggled: Theme.setDark(!Theme.dark)
                }

                ToggleTile {
                    width: (parent.width - 8) / 2
                    title: "Luz nocturna"
                    subtitle: System.tools.hyprsunset ? (System.nightLight ? "Activada" : "Desactivada") : "Falta hyprsunset"
                    active: System.nightLight
                    available: System.tools.hyprsunset === true
                    onToggled: System.nightLight = !System.nightLight
                }

                ToggleTile {
                    width: (parent.width - 8) / 2
                    title: "No molestar"
                    subtitle: Settings.options.dnd ? "Activado" : "Desactivado"
                    active: Settings.options.dnd
                    onToggled: Settings.options.dnd = !Settings.options.dnd
                }

                ToggleTile {
                    width: (parent.width - 8) / 2
                    title: "Stage Manager"
                    subtitle: Settings.options.stageManager ? "Activado" : "Desactivado"
                    active: Settings.options.stageManager
                    onToggled: Stage.toggle()
                }

                ToggleTile {
                    width: (parent.width - 8) / 2
                    title: "Captura"
                    subtitle: "Abrir herramienta"
                    active: false
                    onToggled: Panels.toggle("screenshot")
                }
            }

            // Multimedia
            Column {
                visible: Media.player !== null
                width: parent.width
                spacing: 4
                Label { text: "Reproduciendo"; font.bold: true }
                Label {
                    width: parent.width
                    elide: Text.ElideRight
                    text: Media.player ? (Media.player.trackTitle || "Sin título") : ""
                }
                Label {
                    width: parent.width
                    elide: Text.ElideRight
                    text: Media.player ? Media.player.trackArtist : ""
                    color: Theme.textSecondary
                    font.pixelSize: 11
                }
                Row {
                    spacing: 14
                    GlassButton { text: "⏮"; onClicked: Media.previous() }
                    GlassButton { text: Media.player && Media.player.isPlaying ? "⏸" : "▶"; onClicked: Media.toggle() }
                    GlassButton { text: "⏭"; onClicked: Media.next() }
                }
            }

            // Brillo
            Column {
                visible: Brightness.backend !== "none"
                width: parent.width
                Label { text: "Brillo"; font.bold: true }
                Label { text: Brightness.backendLabel + (Brightness.note !== "" ? " · " + Brightness.note : ""); font.pixelSize: 10; color: Theme.textSecondary; width: parent.width; elide: Text.ElideRight }
                GlassSlider {
                    width: parent.width
                    value: Brightness.value
                    onMoved: v => Brightness.setValue(v)
                }
            }

            // Sonido
            Column {
                width: parent.width
                Label { text: "Sonido"; font.bold: true }
                GlassSlider {
                    width: parent.width
                    visible: Audio.sink !== null && Audio.sink.audio !== null
                    value: Audio.sink && Audio.sink.audio ? Audio.sink.audio.volume : 0
                    onMoved: v => { if (Audio.sink && Audio.sink.audio) Audio.sink.audio.volume = v; }
                }
                Label {
                    visible: Audio.sink === null
                    text: "No hay salida de audio"
                    color: Theme.textSecondary
                }
                Label {
                    visible: Audio.sink !== null
                    text: "Salida: " + Audio.label(Audio.sink) + (win.showOutputs ? "  ▴" : "  ▾")
                    font.pixelSize: 11
                    color: Theme.textSecondary
                    TapHandler { onTapped: win.showOutputs = !win.showOutputs }
                }
                Repeater {
                    model: win.showOutputs ? Audio.sinks : []
                    delegate: Rectangle {
                        required property var modelData
                        width: content.width
                        height: 26
                        radius: 6
                        color: modelData === Audio.sink ? Theme.accent : "transparent"
                        Label {
                            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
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

            // Micrófono
            Column {
                visible: Audio.source !== null && Audio.source.audio !== null
                width: parent.width
                Label {
                    text: "Micrófono" + (Audio.source && Audio.source.audio && Audio.source.audio.muted ? " (silenciado)" : "")
                    font.bold: true
                    TapHandler {
                        onTapped: { if (Audio.source && Audio.source.audio) Audio.source.audio.muted = !Audio.source.audio.muted; }
                    }
                }
                GlassSlider {
                    width: parent.width
                    value: Audio.source && Audio.source.audio ? Audio.source.audio.volume : 0
                    onMoved: v => { if (Audio.source && Audio.source.audio) Audio.source.audio.volume = v; }
                }
            }

            // Batería
            Label {
                visible: win.battery !== null && win.battery.isPresent
                text: win.battery
                    ? "Batería " + Math.round(win.battery.percentage * 100) + "%"
                      + (win.battery.state === UPowerDeviceState.Charging ? " · cargando" : "")
                    : ""
            }

            // Móvil (KDE Connect)
            Column {
                visible: KdeConnect.devices.some(d => d.paired && d.reachable)
                width: parent.width
                Label { text: "Móvil"; font.bold: true }
                Repeater {
                    model: KdeConnect.devices.filter(d => d.paired && d.reachable)
                    delegate: Label {
                        required property var modelData
                        text: modelData.name + (modelData.battery >= 0 ? " · " + modelData.battery + " %" + (modelData.charging ? " ⚡" : "") : "")
                        color: Theme.textSecondary
                    }
                }
            }

            // Dispositivos conectados
            Column {
                visible: win.btConnected.length > 0
                width: parent.width
                Label { text: "Dispositivos conectados"; font.bold: true }
                Repeater {
                    model: win.btConnected
                    delegate: Label {
                        required property var modelData
                        text: modelData.name
                        color: Theme.textSecondary
                    }
                }
            }

            // Dependencias que faltan
            Column {
                visible: System.missing.length > 0 && System.tools.nmcli !== undefined
                width: parent.width
                Label { text: "Faltan utilidades"; font.bold: true; font.pixelSize: 11; color: Theme.textSecondary }
                Repeater {
                    model: System.missing
                    delegate: Label {
                        required property string modelData
                        width: content.width
                        text: modelData + ": " + System.hints[modelData]
                        font.pixelSize: 11
                        color: Theme.textSecondary
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
