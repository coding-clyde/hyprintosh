pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Búsqueda inteligente por contenido: usa scripts/hyprintosh-index.py (SQLite FTS5) para indexar Documentos,
// Escritorio, Descargas y las notas, y consultar por texto, frases, prefijos y filtros (tipo:, en:, antes:, despues:).
Singleton {
    id: root

    readonly property string script: Quickshell.shellDir + "/../scripts/hyprintosh-index.py"
    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
                                         + "/hyprintosh/smartsearch.json"

    property alias config: adapter
    // Carpetas efectivas: las del usuario o, si no hay ninguna, las de siempre.
    readonly property var folders: adapter.folders.length > 0 ? adapter.folders : defaultFolders
    readonly property var adapterFolders: adapter.folders   // solo las que eligió el usuario
    readonly property var defaultFolders: [
        Files.userDirs.documents || Files.home + "/Documents",
        Files.userDirs.desktop || Files.home + "/Desktop",
        Files.userDirs.downloads || Files.home + "/Downloads"
    ]

    property bool pythonOk: true
    property bool indexing: false
    property string progress: ""
    property var status: ({ indexed: false })
    property var hits: []
    property bool searching: false
    property string error: ""
    property string lastQuery: ""

    function reindex(full) {
        if (indexing) return;
        indexing = true;
        progress = "Preparando…";
        error = "";
        const cmd = ["python3", script, "index", "--max-mb", String(adapter.maxMb)];
        for (const f of folders) cmd.push("--root", f);
        if (full) cmd.push("--full");
        indexer.command = cmd;
        indexer.running = true;
    }

    function refreshStatus() { statusProc.running = true }

    function clearIndex() { clearProc.running = true }

    // Se llama desde Spotlight con lo que va detrás del "?".
    function search(text) {
        const t = text.trim();
        lastQuery = t;
        if (t === "") { hits = []; searching = false; return; }
        searching = true;
        queryProc.running = false;
        queryProc.command = ["python3", script, "query", t, "--limit", "30"];
        queryProc.running = true;
    }

    function addFolder(path) {
        path = path.trim();
        if (path === "" || folders.indexOf(path) >= 0) return;
        adapter.folders = folders.concat([path]);
        file.writeAdapter();
    }

    function removeFolder(path) {
        adapter.folders = folders.filter(f => f !== path);
        file.writeAdapter();
    }

    Component.onCompleted: { refreshStatus() }

    FileView {
        id: file
        path: root.configPath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }

        JsonAdapter {
            id: adapter
            property bool enabled: true
            property var folders: []
            property int intervalMin: 30
            property real maxMb: 25
        }
    }

    // Reindexado programado (solo cambios: es incremental y rápido si nada ha cambiado).
    Timer {
        interval: Math.max(5, adapter.intervalMin) * 60000
        running: adapter.enabled && root.pythonOk
        repeat: true
        onTriggered: root.reindex(false)
    }
    Timer { interval: 20000; running: adapter.enabled; onTriggered: root.reindex(false) }   // al arrancar

    Process {
        id: indexer
        stdout: SplitParser {
            onRead: line => {
                try {
                    const e = JSON.parse(line);
                    if (e.event === "progress") root.progress = e.scanned + " archivos revisados…";
                    else if (e.event === "done") root.progress = "";
                    else if (e.event === "error") root.error = e.error;
                } catch (err) {}
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim() !== "") root.error = text.trim().split("\n").pop() }
        onExited: code => {
            root.indexing = false;
            if (code !== 0 && root.error === "") root.error = "El indexador terminó con error " + code;
            root.refreshStatus();
        }
    }

    Process {
        id: statusProc
        command: ["python3", root.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.status = JSON.parse(text); root.pythonOk = true; }
                catch (e) { root.pythonOk = false; root.error = "No se pudo ejecutar python3 o el indexador" }
            }
        }
    }

    Process {
        id: clearProc
        command: ["python3", root.script, "clear"]
        onExited: { root.hits = []; root.refreshStatus() }
    }

    Process {
        id: queryProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.searching = false;
                try {
                    const r = JSON.parse(text);
                    root.hits = r.ok ? r.results : [];
                    if (!r.ok && r.error) root.error = r.error;
                } catch (e) { root.hits = [] }
            }
        }
    }
}
