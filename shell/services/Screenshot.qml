pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Capturas con grim y slurp. Guarda en ~/Pictures/Screenshots, copia al portapapeles y avisa.
Singleton {
    id: root

    property string mode: "screen"

    // mode: screen | window | region
    function capture(m) {
        Panels.close();
        mode = m;
        delay.restart();   // deja tiempo a que el panel desaparezca de la imagen
    }

    Timer {
        id: delay
        interval: 300
        onTriggered: shot.running = true
    }

    // Carpeta de capturas: la que elijas en Ajustes > General o ~/Pictures/Screenshots.
    readonly property string shotDir: Settings.options.screenshotDir !== "" ? Settings.options.screenshotDir
        : Quickshell.env("HOME") + "/Pictures/Screenshots"

    Process {
        id: shot
        command: ["sh", "-c", `
            mode="$1"
            dir="$2"
            mkdir -p "$dir"
            f="$dir/Captura_$(date +%Y-%m-%d_%H-%M-%S).png"
            case "$mode" in
              region) g=$(slurp) || exit 0; grim -g "$g" "$f" ;;
              window) g=$(hyprctl -j activewindow | python3 -c 'import json,sys; w=json.load(sys.stdin); print("%d,%d %dx%d" % (w["at"][0], w["at"][1], w["size"][0], w["size"][1]))') && grim -g "$g" "$f" ;;
              *) grim "$f" ;;
            esac || { notify-send "Captura fallida" "No se pudo guardar la imagen"; exit 1; }
            wl-copy < "$f"
            notify-send -i "$f" "Captura guardada" "$f"`, "sh", root.mode, root.shotDir]
    }
}
