pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../modules/calendar/ics.js" as Ics

// Calendarios .ics de ~/.local/share/hyprintosh/calendar/ (solo lectura) y eventos propios en propios.ics.
// Los archivos se leen con sh y argumentos posicionales; el texto del calendario nunca entra en una orden.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share")
        + "/hyprintosh/calendar"
    property var external: []
    property var ownEvents: []
    readonly property var events: external.concat(ownEvents)
    property var warnings: []
    property string notice: ""
    property bool loaded: false

    function refresh() {
        if (!reader.running) reader.running = true;
        if (ownFile.path !== "") ownFile.reload();
    }

    function agendaFor(from, to) { return Ics.agenda(events, from, to, 300); }
    function daysWith(from, to) { return Ics.daysWithEvents(events, from, to); }

    // Añade un evento propio (no repetitivo). ev: { summary, start: Date, end: Date, allDay, location }
    function add(ev) {
        const uid = "hyp-" + Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36);
        const item = {
            uid: uid,
            summary: ev.summary,
            location: ev.location || "",
            description: "",
            start: ev.start,
            end: ev.end || new Date(ev.start.getTime() + 3600000),
            allDay: ev.allDay === true
        };
        writeOwn(ownEvents.concat([item]));
        return uid;
    }

    function remove(uid) { writeOwn(ownEvents.filter(e => e.uid !== uid)); }

    property var pendingWrite: null

    function writeOwn(list) {
        pendingWrite = list;
        mkdir.running = true;
    }

    Process {
        id: reader
        command: ["sh", "-c", "for f in \"$1\"/*.ics; do [ -f \"$f\" ] && cat \"$f\" && echo; done", "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                const r = Ics.parseIcs(text);
                root.external = r.events;
                root.warnings = r.warnings;
                root.loaded = true;
            }
        }
    }

    Process {
        id: mkdir
        command: ["mkdir", "-p", root.dir]
        onExited: code => {
            if (code !== 0) { root.notice = "No se pudo crear " + root.dir; return; }
            const list = root.pendingWrite || [];
            ownFile.setText(Ics.buildCalendar(list));
            root.ownEvents = list;
        }
    }

    FileView {
        id: ownFile
        path: root.dir + "/propios.ics"
        onLoaded: root.ownEvents = Ics.parseIcs(text()).events
        onLoadFailed: error => {
            root.ownEvents = [];
            if (error !== FileViewError.FileNotFound) root.notice = "Eventos propios ilegibles.";
        }
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 300000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
