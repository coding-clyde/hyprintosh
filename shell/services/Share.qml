pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "continuity.js" as C
import qs.services

// Compartir (estilo AirDrop): envía archivos, enlaces y texto con kdeconnect-cli (un proceso por orden, argv)
// y lleva el historial en ~/.config/hyprintosh/share.json. Observa Descargas y avisa de archivos nuevos;
// no puede distinguir si llegaron por KDE Connect o por el navegador, así que lo dice así.
Singleton {
    id: root

    property bool open: false
    readonly property alias options: adapter
    readonly property var targets: C.sendableDevices(KdeConnect.devices)
    readonly property string downloads: Files.userDirs.downloads || Files.home + "/Downloads"
    readonly property var history: adapter.history

    property bool busy: false
    property var results: []          // [{ name, path, ok, text }] del último envío
    property string notice: ""
    property var queue: []
    property var current: null
    property var scanState: null

    function statusOf(d) { return C.deviceStatus(d); }
    function humanSize(n) { return C.humanSize(n); }
    function parseUris(text) { return C.parseUriList(text); }
    function baseName(p) { return String(p).split("/").pop(); }

    function toggle() {
        if (open) { open = false; return; }
        Handoff.prepare(() => { root.open = true; });
    }

    // Pone órdenes en cola y las ejecuta una a una. Cada orden es { name, path, argv, kind, device }.
    function enqueue(items) {
        if (busy) { notice = "Espera a que termine el envío anterior."; return false; }
        if (!KdeConnect.available) { notice = KdeConnect.error !== "" ? KdeConnect.error : "KDE Connect no está disponible todavía."; return false; }
        if (items.length === 0) { notice = "No hay nada que enviar."; return false; }
        notice = "";
        results = [];
        queue = items.slice();
        busy = true;
        next();
        return true;
    }

    // Envía rutas de archivo a un dispositivo. Las rutas no válidas se muestran como error, sin ejecutar nada.
    function sendFiles(deviceId, paths) {
        const r = C.shareCommands(deviceId, paths);
        results = r.rejected.map(x => ({ name: baseName(x.path), path: x.path, ok: false, text: x.reason, kind: "archivo", dir: "out" }));
        if (r.cmds.length === 0 && r.rejected.length === 0) { notice = "Añade al menos un archivo."; return false; }
        const items = r.cmds.map(c => ({ name: baseName(c.path), path: c.path, argv: c.argv, kind: "archivo", device: deviceId }));
        if (items.length === 0) { notice = "Ningún archivo es válido para enviar."; return false; }
        return enqueue(items);
    }

    function next() {
        if (queue.length === 0) { busy = false; current = null; return; }
        current = queue[0];
        queue = queue.slice(1);
        sender.command = current.argv;
        sender.running = true;
    }

    function finish(code) {
        const err = String(errOut.text || "").trim();
        const ok = code === 0;
        const entry = {
            name: current.name, path: current.path || "", ok: ok, dir: "out", kind: current.kind, device: current.device,
            text: ok ? "Enviado" : (code === 127 ? "No se pudo ejecutar kdeconnect-cli (instala kdeconnect)" : "Error " + code + (err !== "" ? ": " + err : "")),
            ts: Date.now()
        };
        results = results.concat([entry]);
        record(entry);
        next();
    }

    function record(entry) {
        adapter.history = C.addHistory(adapter.history, entry, 100);
        store.writeAdapter();
    }

    function setReceive(on) { adapter.receive = on; store.writeAdapter(); }

    function arrived(f) {
        record({ name: f.name, path: downloads + "/" + f.name, size: f.size, dir: "in", ok: true, kind: "archivo",
                 text: "Nuevo en Descargas", ts: Date.now() });
        if (System.tools["notify-send"] === true)
            Quickshell.execDetached(["notify-send", "-a", "Compartir", "Nuevo en Descargas", f.name + " (" + C.humanSize(f.size) + ")"]);
    }

    Timer {
        interval: 4000
        running: adapter.receive
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!scan.running) scan.running = true
    }

    Process {
        id: scan
        command: ["find", root.downloads, "-maxdepth", "1", "-type", "f", "-printf", "%f\t%s\t%T@\n"]
        stdout: StdioCollector {
            id: listing
            onStreamFinished: {
                const r = C.scanReceived(root.scanState, C.parseListing(listing.text));
                root.scanState = r.state;
                for (const f of r.ready) root.arrived(f);
            }
        }
    }

    Process {
        id: sender
        stderr: StdioCollector { id: errOut }
        onExited: (code, status) => root.finish(code)
    }

    FileView {
        id: store
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hyprintosh/share.json"
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            else
                console.warn("[hyprintosh] share.json ilegible:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property var history: []
            property bool receive: true
        }
    }
}
