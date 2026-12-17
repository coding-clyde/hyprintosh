import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Aplicaciones predeterminadas con xdg-mime. Cambiar recorre las apps que declaran ese tipo.
Column {
    spacing: 16

    readonly property var categories: [
        { name: "Navegador", mimes: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"] },
        { name: "Correo", mimes: ["x-scheme-handler/mailto"] },
        { name: "PDF", mimes: ["application/pdf"] },
        { name: "Imágenes", mimes: ["image/png", "image/jpeg"] },
        { name: "Vídeo", mimes: ["video/mp4", "video/x-matroska"] },
        { name: "Música", mimes: ["audio/mpeg"] },
        { name: "Texto", mimes: ["text/plain"] }
    ]
    property var rows: []      // [{ name, mimes, current, options }]

    // Por categoría: "nombre|default|apps separadas por espacios"
    Process {
        id: scan
        command: ["sh", "-c", `
            for spec in "$@"; do
              m=\${spec%%:*}; rest=\${spec#*:}
              def=$(xdg-mime query default "$m" 2>/dev/null)
              apps=$(grep -lF -e "$m;" /usr/share/applications/*.desktop "$HOME"/.local/share/applications/*.desktop 2>/dev/null | xargs -r -n1 basename | sed 's/\\.desktop$//' | sort -u | tr '\\n' ' ')
              printf '%s|%s|%s\\n' "$rest" "\${def%.desktop}" "$apps"
            done`, "sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                const lines = text.split("\n").filter(l => l.includes("|"));
                lines.forEach((l, i) => {
                    const p = l.split("|");
                    const cat = categories[i];
                    out.push({ name: cat.name, mimes: cat.mimes, current: p[1], options: p[2].trim().split(" ").filter(x => x !== "") });
                });
                rows = out;
            }
        }
    }

    Process { id: setter; onExited: scan.running = true }

    Component.onCompleted: refresh()
    function refresh() {
        // Un argumento por categoría: "mime1 mime2:Nombre"; el primer mime sirve para consultar.
        scan.command = ["sh", "-c", scan.command[2], "sh"].concat(categories.map(c => c.mimes[0] + ":" + c.name));
        scan.running = true;
    }

    function cycle(row) {
        if (row.options.length === 0) return;
        const i = row.options.indexOf(row.current);
        const next = row.options[(i + 1) % row.options.length];
        setter.command = ["sh", "-c", 'd="$1"; shift; for m in "$@"; do xdg-mime default "$d.desktop" "$m"; done', "sh", next].concat(row.mimes);
        setter.running = true;
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: rows
            delegate: SettingsRow {
                required property var modelData
                title: modelData.name
                subtitle: modelData.options.length === 0 ? "Ninguna aplicación declarada para este tipo" : "Predeterminada: " + (modelData.current !== "" ? modelData.current : "ninguna")
                GlassButton {
                    text: "Cambiar"
                    enabled: modelData.options.length > 1
                    onClicked: cycle(modelData)
                }
            }
        }
    }
}
