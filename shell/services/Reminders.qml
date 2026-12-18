pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../modules/calendar/remind.js" as Remind

// Recordatorios persistentes en ~/.config/hyprintosh/reminders.json.
// Avisa cada 30 s con notify-send (argv, nunca sh -c con texto del usuario) y pide el sonido por IPC.
Singleton {
    id: root

    readonly property alias options: adapter
    readonly property string filePath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
        + "/hyprintosh/reminders.json"

    // Lista saneada (los campos inválidos se descartan al leer).
    readonly property var items: Remind.sanitize(adapter.items)
    readonly property var pending: items.filter(r => !r.done)

    property string notice: ""

    FileView {
        path: root.filePath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.tick()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
            else console.warn("[hyprintosh] recordatorios ilegibles:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property var items: []
            property int snoozeMinutes: 15
            property bool sound: true
        }
    }

    function save(list) { adapter.items = Remind.sanitize(list); }

    function find(id) {
        for (const r of items) if (r.id === id) return r;
        return null;
    }

    // Crea un recordatorio desde texto natural. Devuelve el análisis (ok=false si no hay título).
    function addText(text) {
        const now = new Date();
        const p = Remind.parse(text, now);
        if (!p.ok) return p;
        const item = {
            id: Remind.newId(now),
            title: p.title,
            notes: "",
            list: "Recordatorios",
            priority: p.priority,
            due: p.due ? p.due.toISOString() : null,
            repeat: p.repeat,
            done: false,
            doneAt: null,
            snoozedUntil: null,
            firedKey: null
        };
        save(items.concat([item]));
        return p;
    }

    function update(id, patch) {
        save(items.map(r => r.id === id ? Object.assign({}, r, patch) : r));
    }

    function remove(id) { save(items.filter(r => r.id !== id)); }

    function complete(id) {
        const r = find(id);
        if (r) update(id, Remind.completed(r, new Date()));
    }

    function snooze(id, minutes) {
        const r = find(id);
        if (r) update(id, Remind.snoozed(r, minutes === undefined ? adapter.snoozeMinutes : minutes, new Date()));
    }

    function clearDone() { save(items.filter(r => !r.done)); }

    function notify(title, body) {
        if (System.tools["notify-send"] === true)
            Quickshell.execDetached(["notify-send", "-a", "Recordatorios", "-i", "appointment-soon", "--", title, body]);
        else
            root.notice = "Falta notify-send: instala libnotify para ver los avisos.";
        if (adapter.sound)
            Quickshell.execDetached(["qs", "-c", "hyprintosh", "ipc", "call", "sound", "play", "reminder"]);
    }

    // Avisos: los recién vencidos se notifican uno a uno; los perdidos (p. ej. al iniciar) se resumen en uno.
    function tick() {
        const now = new Date();
        const due = Remind.dueNow(items, now);
        if (!due.length) return;
        const cls = Remind.classify(due, now, 120000);
        const patches = {};
        for (const r of due) patches[r.id] = Remind.fired(r, now);
        save(items.map(r => patches[r.id] ? Object.assign({}, r, patches[r.id]) : r));
        for (const r of cls.fresh) {
            const when = Remind.formatDue(Remind.effectiveTime(r), now);
            notify(r.title, when + (r.priority === 2 ? " · prioridad alta" : ""));
        }
        if (cls.missed.length)
            notify("Recordatorios pendientes", cls.missed.length + (cls.missed.length === 1 ? " aviso anterior" : " avisos anteriores") + ": " + cls.missed.slice(0, 3).map(r => r.title).join(", "));
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.tick()
    }
}
