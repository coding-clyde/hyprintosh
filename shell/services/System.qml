pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Brillo, luz nocturna y utilidades opcionales del sistema.
Singleton {
    id: root

    property var tools: ({})            // herramienta -> instalada
    property bool hasBrightness: false
    property real brightness: 0
    property alias nightLight: night.running

    readonly property var wanted: ["brightnessctl", "hyprsunset", "nmcli", "wl-copy", "gsettings"]
    readonly property var hints: ({
        brightnessctl: "sudo pacman -S brightnessctl",
        hyprsunset: "sudo pacman -S hyprsunset",
        nmcli: "sudo pacman -S networkmanager",
        "wl-copy": "sudo pacman -S wl-clipboard",
        gsettings: "sudo pacman -S glib2"
    })
    readonly property var missing: wanted.filter(t => tools[t] !== true)

    function refresh() { probe.running = true; if (tools.brightnessctl !== false) bright.running = true }

    function setBrightness(value) {
        brightness = value;
        Quickshell.execDetached(["brightnessctl", "-c", "backlight", "set", Math.round(value * 100) + "%"]);
    }

    Component.onCompleted: refresh()

    Process {
        id: probe
        command: ["sh", "-c", "for t in " + root.wanted.join(" ") + "; do command -v $t >/dev/null && echo $t; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const name of root.wanted)
                    found[name] = text.split("\n").includes(name);
                root.tools = found;
            }
        }
    }

    // Formato de brightnessctl -m: dispositivo,clase,actual,porcentaje,máximo
    Process {
        id: bright
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\n")[0].split(",");
                root.hasBrightness = f.length >= 5;
                if (root.hasBrightness)
                    root.brightness = parseInt(f[3]) / 100;
            }
        }
        onExited: code => {
            if (code !== 0)
                root.hasBrightness = false;
        }
    }

    // La luz nocturna dura lo que dura el proceso hyprsunset.
    Process {
        id: night
        command: ["hyprsunset", "-t", String(Settings.options.nightLightTemp)]
    }
}
