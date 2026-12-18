pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "continuity.js" as C
import qs.services

// Continuidad (handoff): envía a otro dispositivo lo que tienes abierto (archivo de Notas, Visor o Galería, URL
// del navegador) o el portapapeles. Finder todavía no expone su selección: solo llega la carpeta, que se rechaza.
Singleton {
    id: root

    property var plan: ({ kind: "none", label: "", items: [], hint: "", source: "" })
    property var window: ({ title: "", cls: "" })
    property string clipText: ""
    property var pending: null

    // Captura la ventana activa y el portapapeles ANTES de que Compartir tome el foco; luego llama a `done`.
    function prepare(done) {
        pending = done;
        if (!activeWin.running) activeWin.running = true;
    }

    function build() {
        plan = C.handoffPlan({
            title: window.title, cls: window.cls,
            finder: { path: AppWindows.finderPath, selection: [] },
            gallery: { file: AppWindows.galleryFile },
            pdf: { file: AppWindows.pdfFile },
            notes: { file: AppWindows.notesFile },
            clipboard: clipText
        });
        const d = pending;
        pending = null;
        if (d) d();
    }

    // Convierte el plan en órdenes argv para un dispositivo y las pone en cola en Share.
    function send(deviceId) {
        const items = [];
        for (const it of plan.items) {
            if (it.type === "folder") { Share.notice = "Finder no envía carpetas: selecciona archivos dentro de Finder o usa un archivo de Notas, Visor o Galería."; return false; }
            let argv = null;
            if (it.type === "file") {
                const s = C.shareCommands(deviceId, [it.value]);
                if (s.cmds.length === 1) argv = s.cmds[0].argv;
            } else if (it.type === "url") argv = C.shareUrlCommand(deviceId, it.value);
            else if (it.type === "text") argv = C.shareTextCommand(deviceId, it.value);
            if (!argv) { Share.notice = "No se pudo preparar el elemento «" + it.label + "» para enviarlo."; return false; }
            items.push({ name: it.label, path: it.type === "file" ? it.value : "", argv: argv, kind: "continuidad", device: deviceId });
        }
        return Share.enqueue(items);
    }

    Process {
        id: activeWin
        command: ["hyprctl", "-j", "activewindow"]
        stdout: StdioCollector {
            onStreamFinished: {
                let j = {};
                try { j = JSON.parse(text) || {}; } catch (e) { j = {}; }
                root.window = { title: String(j.title || ""), cls: String(j.class || "") };
                if (!clip.running) clip.running = true;
            }
        }
    }

    Process {
        id: clip
        command: ["wl-paste", "--no-newline"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.clipText = text;
                root.build();
            }
        }
    }
}
