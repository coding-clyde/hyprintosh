pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import "hypr.js" as H

// Punto único para ordenar cosas a Hyprland. Recibe dispatchers clásicos ("killactive",
// "fullscreen 1"...) y los traduce a Lua (hl.dsp.*) si Hyprland usa configuración Lua (>= 0.55).
Singleton {
    id: root

    property bool lua: true     // se confirma al arrancar con una sonda

    function dispatch(cmd) {
        if (!lua) {
            Hyprland.dispatch(cmd);
            return true;
        }
        const expr = H.translate(cmd);
        if (expr === null) {
            console.warn("[hyprintosh] dispatcher sin traducción a Lua:", cmd);
            return false;
        }
        Hyprland.dispatch(expr);
        return true;
    }

    // Con Lua, un dispatcher clásico responde con un error que menciona hl.dispatch.
    Process {
        running: true
        command: ["hyprctl", "dispatch", "hyprintosh_probe"]
        stdout: StdioCollector {
            onStreamFinished: root.lua = text.indexOf("hl.dispatch") >= 0 || text.indexOf("hl.dsp") >= 0
        }
    }
}
