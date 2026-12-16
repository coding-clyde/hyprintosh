pragma Singleton

import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// Reproductor activo (MPRIS): el que está sonando o, si no, el primero.
Singleton {
    readonly property var player: {
        const ps = Mpris.players.values;
        return ps.find(p => p.isPlaying) ?? ps[0] ?? null;
    }

    function toggle() { if (player) player.togglePlaying() }
    function pause() { if (player) player.pause() }
    function next() { if (player) player.next() }
    function previous() { if (player) player.previous() }
}
