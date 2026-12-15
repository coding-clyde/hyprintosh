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

    PwObjectTracker {
        objects: root.sinks.concat(root.sources)
    }
}
