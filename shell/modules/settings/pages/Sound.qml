import Quickshell.Services.Pipewire
import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    // Sin PipeWire o sin dispositivos la página quedaba en blanco.
    Label {
        width: parent.width
        visible: Audio.sink === null && Audio.source === null && Audio.sinks.length === 0 && Audio.sources.length === 0
        text: "No hay dispositivos de audio. Comprueba que PipeWire está en marcha."
        color: Theme.textSecondary
        wrapMode: Text.WordWrap
    }

    // Salida
    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Volumen de salida"
            visible: Audio.sink !== null && Audio.sink.audio !== null
            Label { text: Audio.sink && Audio.sink.audio ? Math.round(Audio.sink.audio.volume * 100) + "%" : "" }
            GlassSlider {
                value: Audio.sink && Audio.sink.audio ? Audio.sink.audio.volume : 0
                onMoved: v => { if (Audio.sink && Audio.sink.audio) Audio.sink.audio.volume = v; }
            }
            GlassSwitch {
                checked: Audio.sink && Audio.sink.audio ? !Audio.sink.audio.muted : false
                onToggled: Audio.sink.audio.muted = !Audio.sink.audio.muted
            }
        }

        Repeater {
            model: Audio.sinks
            delegate: SettingsRow {
                required property var modelData
                title: Audio.label(modelData)
                subtitle: modelData === Audio.sink ? "Salida actual" : ""
                GlassButton {
                    text: "Usar"
                    enabled: modelData !== Audio.sink
                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                }
            }
        }
    }

    // Entrada
    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Volumen de entrada"
            visible: Audio.source !== null && Audio.source.audio !== null
            Label { text: Audio.source && Audio.source.audio ? Math.round(Audio.source.audio.volume * 100) + "%" : "" }
            GlassSlider {
                value: Audio.source && Audio.source.audio ? Audio.source.audio.volume : 0
                onMoved: v => { if (Audio.source && Audio.source.audio) Audio.source.audio.volume = v; }
            }
            GlassSwitch {
                checked: Audio.source && Audio.source.audio ? !Audio.source.audio.muted : false
                onToggled: Audio.source.audio.muted = !Audio.source.audio.muted
            }
        }

        Repeater {
            model: Audio.sources
            delegate: SettingsRow {
                required property var modelData
                title: Audio.label(modelData)
                subtitle: modelData === Audio.source ? "Entrada actual" : ""
                GlassButton {
                    text: "Usar"
                    enabled: modelData !== Audio.source
                    onClicked: Pipewire.preferredDefaultAudioSource = modelData
                }
            }
        }
    }
}
