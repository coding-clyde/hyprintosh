pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "continuity.js" as C
import qs.services

// Historial del portapapeles con cliphist + wl-clipboard. Lo copiado se guarda en disco
// (cache de cliphist), incluidas contraseñas: se puede pausar y borrar desde el panel.
// Extras propios en ~/.config/hyprintosh/clipboard-extra.json: fijados, snippets, hora de primera vista
// (para filtrar por fecha) y la sincronización con dispositivos (scripts/clipsync.sh).
Singleton {
    id: root

    property var items: []        // [{ id, preview }] (cliphist)
    readonly property bool available: System.tools["cliphist"] === true
        && System.tools["wl-paste"] === true && System.tools["wl-copy"] === true
    readonly property bool watching: available && Settings.options.clipboardHistory
    readonly property alias extras: extraAdapter
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hyprintosh"
    readonly property string clipsyncScript: Quickshell.shellDir + "/../scripts/clipsync.sh"
    readonly property bool syncPossible: System.tools["wl-paste"] === true && KdeConnect.available
    property string syncStatus: ""
    property bool booted: false

    // Elementos con tipo, hora de primera vista y si están fijados: lo que filtra la búsqueda.
    readonly property var annotated: items.map(i => ({
        id: i.id, preview: i.preview, type: C.clipType(i.preview),
        ts: extraAdapter.seen[i.id] || 0, pinned: extraAdapter.pins.indexOf(i.preview) >= 0
    }))

    function refresh() { if (available) list.running = true }

    function search(query) {
        return C.searchClips(annotated, query, Date.now()).sort((a, b) => (b.pinned ? 1 : 0) - (a.pinned ? 1 : 0));
    }

    function copy(item) {
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", item.id]);
    }

    function copyText(text) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy', "sh", text]);
    }

    function wipe() {
        Quickshell.execDetached(["cliphist", "wipe"]);
        items = [];
    }

    function saveExtras() { extraStore.writeAdapter() }

    function isPinned(preview) { return extraAdapter.pins.indexOf(preview) >= 0 }
    function togglePin(preview) {
        const p = extraAdapter.pins.slice();
        const i = p.indexOf(preview);
        if (i >= 0) p.splice(i, 1);
        else if (p.length < 50) p.push(preview);
        extraAdapter.pins = p;
        saveExtras();
    }

    function addSnippet(name, text) {
        if (!C.validName(name) || String(text) === "") return false;
        extraAdapter.snippets = extraAdapter.snippets.concat([{ id: Date.now().toString(36), name: name.trim(), text: String(text) }]);
        saveExtras();
        return true;
    }
    function removeSnippet(id) {
        extraAdapter.snippets = extraAdapter.snippets.filter(s => s.id !== id);
        saveExtras();
    }

    // ── Sincronización con dispositivos ──
    function syncDeviceOn(id) { return extraAdapter.syncDevices.indexOf(id) >= 0 }

    function setSyncDevice(id, on) {
        if (!C.validDeviceId(id)) return;
        const d = extraAdapter.syncDevices.filter(x => x !== id);
        extraAdapter.syncDevices = on ? d.concat([id]) : d;
        writeDevices();
        saveExtras();
    }

    function setSync(on) {
        extraAdapter.sync = on;
        if (on && extraAdapter.syncDevices.length === 0) syncStatus = "Elige al menos un dispositivo para sincronizar.";
        else if (on && !syncPossible) syncStatus = "Faltan wl-clipboard o kdeconnect (sudo pacman -S wl-clipboard kdeconnect).";
        else syncStatus = "";
        if (on) writeDevices();
        saveExtras();
    }

    // El script lee ~/.config/hyprintosh/clipsync.devices en cada copia, así que basta con escribirlo.
    function writeDevices() {
        Quickshell.execDetached(["sh", "-c",
            'd="$1"; shift; mkdir -p "$d" && f="$d/clipsync.devices" && : >"$f" && for i in "$@"; do printf "%s\\n" "$i" >>"$f"; done',
            "sh", configDir].concat(extraAdapter.syncDevices));
    }

    // Pausa del usuario: el fichero que el script respeta (no se envía nada mientras exista).
    function setPaused(on) {
        extraAdapter.paused = on;
        saveExtras();
        Quickshell.execDetached(["sh", "-c",
            'mkdir -p "$1" && if [ "$2" = 1 ]; then : >"$1/clipsync.paused"; else rm -f "$1/clipsync.paused"; fi',
            "sh", configDir, on ? "1" : "0"]);
    }

    onWatchingChanged: {
        textWatch.running = watching;
        imageWatch.running = watching;
    }

    // Si un vigilante muere, se reinicia a los 3 s.
    Timer {
        id: restart
        interval: 3000
        onTriggered: {
            textWatch.running = root.watching;
            imageWatch.running = root.watching;
        }
    }

    Process {
        id: textWatch
        command: ["wl-paste", "--type", "text", "--watch", "cliphist", "store"]
        onExited: if (root.watching) restart.start()
    }

    Process {
        id: imageWatch
        command: ["wl-paste", "--type", "image", "--watch", "cliphist", "store"]
        onExited: if (root.watching) restart.start()
    }

    // Sincronizador: vive mientras el conmutador esté activado y haya herramientas.
    Process {
        id: sync
        running: extraAdapter.sync && root.syncPossible
        command: [root.clipsyncScript, "watch"]
        onExited: (code, status) => {
            if (extraAdapter.sync && code !== 0)
                root.syncStatus = "El sincronizador paró (código " + code + "). Revisa wl-clipboard, kdeconnect y scripts/clipsync.sh.";
        }
    }

    Process {
        id: list
        command: ["sh", "-c", "cliphist list | head -150"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab > 0)
                        out.push({ id: line.slice(0, tab), preview: line.slice(tab + 1) });
                }
                root.items = out;
                // Primera vez visto: así «fecha:hoy» funciona aunque cliphist no guarde la hora.
                extraAdapter.seen = C.stampSeen(extraAdapter.seen, out.map(i => i.id), Date.now());
                root.saveExtras();
            }
        }
    }

    FileView {
        id: extraStore
        path: root.configDir + "/clipboard-extra.json"
        onAdapterUpdated: if (!root.booted) { root.booted = true; root.setPaused(extraAdapter.paused); }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                writeAdapter();
                root.booted = true;
            } else
                console.warn("[hyprintosh] clipboard-extra.json ilegible:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: extraAdapter
            property var pins: []
            property var snippets: []
            property var seen: ({})
            property bool sync: false
            property var syncDevices: []
            property bool paused: false
        }
    }
}
