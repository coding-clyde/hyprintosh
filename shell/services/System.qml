pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Luz nocturna y utilidades opcionales del sistema.
Singleton {
    id: root

    property var tools: ({})            // herramienta -> instalada
    property string userName: Quickshell.env("USER") ?? ""   // nombre completo si la cuenta lo tiene
    property alias nightLight: night.running

    readonly property var wanted: ["brightnessctl", "ddcutil", "mpv", "mpvpaper", "libreoffice", "hyprsunset", "nmcli", "wl-copy", "wl-paste", "cliphist", "grim", "slurp", "hyprlock", "notify-send", "gsettings"]
    readonly property var hints: ({
        brightnessctl: "sudo pacman -S brightnessctl",
        ddcutil: "sudo pacman -S ddcutil",
        mpv: "sudo pacman -S mpv",
        mpvpaper: "yay -S mpvpaper   (AUR)",
        libreoffice: "sudo pacman -S libreoffice-fresh",
        hyprsunset: "sudo pacman -S hyprsunset",
        nmcli: "sudo pacman -S networkmanager",
        "wl-copy": "sudo pacman -S wl-clipboard",
        "wl-paste": "sudo pacman -S wl-clipboard",
        cliphist: "sudo pacman -S cliphist",
        grim: "sudo pacman -S grim",
        slurp: "sudo pacman -S slurp",
        hyprlock: "sudo pacman -S hyprlock",
        "notify-send": "sudo pacman -S libnotify",
        gsettings: "sudo pacman -S glib2"
    })
    readonly property var missing: wanted.filter(t => tools[t] !== true)

    function refresh() { probe.running = true; Brightness.refresh() }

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

    Process {
        running: true
        command: ["sh", "-c", "getent passwd \"$(id -un)\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "") root.userName = text.trim()
        }
    }

    // La luz nocturna dura lo que dura el proceso hyprsunset.
    Process {
        id: night
        command: ["hyprsunset", "-t", String(Settings.options.nightLightTemp)]
    }
}
