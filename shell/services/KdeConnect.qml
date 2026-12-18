pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// KDE Connect por D-Bus (busctl --user) y kdeconnect-cli. Las notificaciones del móvil llegan solas:
// el demonio las publica en org.freedesktop.Notifications, que atiende nuestro servidor.
// Los reproductores del móvil aparecen en MPRIS (servicio Media).
Singleton {
    id: root

    property bool available: false           // kdeconnect-cli instalado y demonio accesible
    property var devices: []                  // [{ id, name, paired, reachable, battery, charging }]
    property string error: ""

    function refresh() { if (!list.running) list.running = true }
    function pair(id) { Quickshell.execDetached(["kdeconnect-cli", "-d", id, "--pair"]) }
    function unpair(id) { Quickshell.execDetached(["kdeconnect-cli", "-d", id, "--unpair"]) }
    function ping(id) { Quickshell.execDetached(["kdeconnect-cli", "-d", id, "--ping"]) }
    function ring(id) { Quickshell.execDetached(["kdeconnect-cli", "-d", id, "--ring"]) }
    function sendClipboard(id) { Quickshell.execDetached(["kdeconnect-cli", "-d", id, "--send-clipboard"]) }
    // Forma con "=": el texto nunca puede leerse como una opción (p. ej. que empiece por "--").
    function sendText(id, text) { Quickshell.execDetached(["kdeconnect-cli", "-d", id, "--share-text=" + text]) }

    Timer { interval: 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    // Una orden: lista de dispositivos con batería (si hay), formato "id|nombre|paired|reachable|batería|cargando"
    Process {
        id: list
        command: ["sh", "-c", `
            command -v kdeconnect-cli >/dev/null || { echo '##missing'; exit 0; }
            kdeconnect-cli -l --id-name-only 2>/dev/null | while read -r id name; do
              [ -z "$id" ] && continue
              st=$(kdeconnect-cli -l 2>/dev/null | grep -F "$id")
              paired=0; reach=0
              case "$st" in *"paired and reachable"*) paired=1; reach=1 ;; *"paired"*) paired=1 ;; esac
              p="/modules/kdeconnect/devices/$id/battery"
              b=$(busctl --user get-property org.kde.kdeconnect "$p" org.kde.kdeconnect.device.battery charge 2>/dev/null | awk '{print $2}')
              c=$(busctl --user get-property org.kde.kdeconnect "$p" org.kde.kdeconnect.device.battery isCharging 2>/dev/null | awk '{print $2}')
              echo "$id|$name|$paired|$reach|\${b:--1}|\${c:-false}"
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.indexOf("##missing") >= 0) {
                    root.available = false;
                    root.devices = [];
                    root.error = "Falta kdeconnect (sudo pacman -S kdeconnect)";
                    return;
                }
                const out = [];
                for (const line of text.split("\n")) {
                    const f = line.split("|");
                    if (f.length < 6) continue;
                    out.push({ id: f[0], name: f[1], paired: f[2] === "1", reachable: f[3] === "1",
                               battery: parseInt(f[4]), charging: f[5] === "true" });
                }
                root.available = true;
                root.error = "";
                root.devices = out;
            }
        }
    }
}
