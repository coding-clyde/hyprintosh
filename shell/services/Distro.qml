pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Logo de la distribución instalada, leído de /etc/os-release (LOGO, ID).
// Si el tema de iconos no tiene ninguno, "logoSource" queda vacío y la barra usa su icono de respaldo.
Singleton {
    id: root

    property url logoSource: ""

    function resolve(names) {
        for (const n of names) {
            if (n === "") continue;
            const p = Quickshell.iconPath(n, true);
            if (p !== "") return p;
        }
        return "";
    }

    Process {
        running: true
        command: ["sh", "-c", ". /etc/os-release 2>/dev/null; echo \"$LOGO|$ID\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const [logo, id] = text.trim().split("|");
                const path = root.resolve([logo, id + "-logo", id, "distributor-logo", "distributor-logo-" + id]);
                root.logoSource = path !== "" ? path : "";
            }
        }
    }
}
