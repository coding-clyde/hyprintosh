pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import "assistant.js" as S

// Asistente: interpreta la orden (assistant.js), comprueba permisos, pide confirmación para lo peligroso
// y ejecuta. Historial y permisos en ~/.config/hyprintosh/assistant.json.
Singleton {
    id: root

    readonly property alias options: adapter
    readonly property string filePath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
        + "/hyprintosh/assistant.json"

    readonly property var permissions: Object.assign({}, S.DEFAULT_PERMISSIONS, adapter.permissions || {})
    readonly property var history: Array.isArray(adapter.history) ? adapter.history : []

    property string reply: ""
    property var pending: null       // { text, plan } esperando confirmación
    property var lastWeb: null       // { query, title, text, url } del último resultado web
    property string webQuery: ""

    FileView {
        path: root.filePath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
            else console.warn("[hyprintosh] asistente: archivo ilegible:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property var history: []
            property var permissions: ({})
        }
    }

    function setPermission(category, on) {
        const p = Object.assign({}, root.permissions);
        p[category] = on === true;
        adapter.permissions = p;
    }

    function clearHistory() { adapter.history = []; }

    function record(text, kind, ok, detail) {
        const entry = { t: new Date().toISOString(), text: text, kind: kind, ok: ok, detail: String(detail || "").slice(0, 300) };
        adapter.history = [entry].concat(history).slice(0, 100);
    }

    // Punto de entrada: una orden escrita o dictada.
    function ask(text) {
        const p = S.plan(text);
        const c = S.check(p, permissions);
        pending = null;
        lastWeb = null;
        if (!c.allowed) {
            reply = c.reason || p.reply;
            record(text, p.kind, false, reply);
            return;
        }
        if (c.needsConfirm) {
            pending = { text: text, plan: p };
            reply = "Confirma para continuar: " + p.summary;
            return;
        }
        execute(text, p);
    }

    function confirm() {
        if (!pending) return;
        const item = pending;
        pending = null;
        execute(item.text, item.plan);
    }

    function cancel() {
        if (pending) record(pending.text, pending.plan.kind, false, "Cancelado por el usuario");
        pending = null;
        reply = "Cancelado";
    }

    function execute(text, p) {
        switch (p.kind) {
        case "actions": {
            const started = Actions.run(p.actions, "Asistente");
            reply = started ? p.summary + "…" : Actions.status;
            record(text, p.kind, started, reply);
            return;
        }
        case "reminder": {
            const r = Reminders.addText(p.text);
            const good = !!r && r.ok !== false;
            reply = good ? "Recordatorio creado: " + p.text : "No he entendido la fecha o el texto del recordatorio.";
            record(text, p.kind, good, reply);
            return;
        }
        case "files":
            // La búsqueda por contenido de Spotlight empieza por "?".
            Spotlight.show();
            Spotlight.query = "?" + p.query;
            reply = "Búsqueda abierta en Spotlight: " + p.query;
            record(text, p.kind, true, reply);
            return;
        case "web":
            runWeb(p.query);
            record(text, p.kind, true, "Consulta web: " + p.query);
            return;
        case "reply":
            reply = p.reply;
            record(text, p.kind, true, p.reply);
            return;
        }
        reply = p.reply;
        record(text, p.kind, false, p.reply);
    }

    // Consulta a la API de DuckDuckGo. La URL se pasa como argumento posicional de sh (no se interpola).
    function runWeb(q) {
        webQuery = q;
        reply = "Buscando «" + q + "»…";
        web.command = ["sh", "-c",
            'command -v curl >/dev/null 2>&1 || { echo "Falta curl (paquete curl)" >&2; exit 127; }; curl -sf --max-time 8 "$1"',
            "sh", S.ddgApiUrl(q)];
        web.running = true;
    }

    function openLastWeb() {
        if (!lastWeb) return;
        Actions.run([{ type: "openUrl", url: lastWeb.url }], "Asistente");
    }

    Process {
        id: web
        stderr: StdioCollector { id: webErr }
        stdout: StdioCollector {
            onStreamFinished: {
                let obj = null;
                try { obj = JSON.parse(text); } catch (e) { obj = null; }
                const r = S.parseDdg(obj);
                const url = S.webSearchUrl(root.webQuery);
                if (!r) {
                    root.lastWeb = { query: root.webQuery, title: "", text: "", url: url };
                    root.reply = "Sin respuesta directa para «" + root.webQuery + "». Puedo abrir la búsqueda en el navegador.";
                } else {
                    root.lastWeb = { query: root.webQuery, title: r.title, text: r.text, url: r.url || url };
                    root.reply = (r.title !== "" ? r.title + ": " : "") + r.text;
                }
            }
        }
        onExited: code => {
            if (code !== 0) {
                const msg = webErr.text.trim();
                root.reply = "No se pudo consultar la web" + (msg !== "" ? " (" + msg + ")" : " (¿sin conexión?)") + ".";
            }
        }
    }

    Connections {
        target: Actions
        function onFinished(ok, message) {
            if (root.history.length > 0 && root.history[0].kind === "actions") root.reply = message;
        }
    }
}
