pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Salidas y entradas de audio reales vía PipeWire.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)

    function label(node) { return node ? (node.description || node.nickname || node.name) : "" }

    function volumeStep(delta) {
        if (!sink || !sink.audio) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + delta));
    }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted }
    function toggleMicMute() { if (source && source.audio) source.audio.muted = !source.audio.muted }

    PwObjectTracker {
        objects: root.sinks.concat(root.sources).concat([root.sink, root.source].filter(n => n))
    }
}
