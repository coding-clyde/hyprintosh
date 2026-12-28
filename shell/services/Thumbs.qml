pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Miniaturas de vídeos y PDF (ffmpeg y pdftoppm), en caché. Las imágenes se cargan directamente.
// get(path, kind) devuelve la URL de la miniatura o "" mientras se genera.
Singleton {
    id: root

    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/hyprintosh/thumbs"
    property var ready: ({})
    property var queue: []
    property string current: ""
    property var failed: ({})   // rutas que no se pudieron generar: no se reintentan

    function key(path) {
        let h = 5381;
        for (let i = 0; i < path.length; i++) h = ((h << 5) + h + path.charCodeAt(i)) | 0;
        return (h >>> 0).toString(16);
    }

    function get(path, kind) {
        if (ready[path]) return ready[path];
        if (failed[path]) return "";
        // Se encola después: cambiar la cola dentro de la propia vinculación daba «binding loop».
        if (kind === "video" || kind === "pdf") Qt.callLater(enqueue, path);
        return "";
    }

    function enqueue(path) {
        if (queue.includes(path) || current === path || ready[path] || failed[path]) return;
        queue = queue.concat([path]);
        next();
    }

    function next() {
        if (worker.running || queue.length === 0) return;
        current = queue[0];
        queue = queue.slice(1);
        worker.command = ["sh", "-c", `
            f="$1"; out="$2/$3.jpg"; mkdir -p "$2"
            [ -s "$out" ] && { echo "$out"; exit 0; }
            case "$f" in
              *.pdf|*.PDF) command -v pdftoppm >/dev/null && pdftoppm -jpeg -r 40 -f 1 -l 1 -singlefile "$f" "\${out%.jpg}" ;;
              *) command -v ffmpeg >/dev/null && ffmpeg -loglevel error -y -ss 1 -i "$f" -frames:v 1 -vf scale=320:-1 "$out" ;;
            esac
            [ -s "$out" ] && echo "$out"`, "sh", current, cacheDir, key(current)];
        worker.running = true;
    }

    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim();
                if (out === "") {
                    const f = Object.assign({}, root.failed);
                    f[root.current] = true;
                    root.failed = f;
                } else {
                    const r = Object.assign({}, root.ready);
                    r[root.current] = Files.toUrl(out);
                    root.ready = r;
                }
            }
        }
        onExited: { root.current = ""; root.next(); }
    }
}
