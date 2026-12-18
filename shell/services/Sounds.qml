pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "sounds.js" as S

// Sonidos del sistema con el tema freedesktop. Respeta "No molestar" (salvo error y batería baja)
// y no deja solapar sonidos. Configuración: ~/.config/hyprintosh/sounds.json
// Uso por IPC: qs -c hyprintosh ipc call sound play <evento>
Singleton {
    id: root

    readonly property var themeDirs: [
        "/usr/share/sounds/freedesktop/stereo",
        "/usr/local/share/sounds/freedesktop/stereo",
        (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/sounds/freedesktop/stereo"
    ]
    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
                                         + "/hyprintosh/sounds.json"
    readonly property var eventList: S.eventNames()
    property alias config: adapter
    property var available: ({})        // reproductores encontrados: { "pw-play": true, ... }
    readonly property var player: S.choosePlayer(available)   // null si no hay ninguno
    property string notice: ""          // último aviso (sin reproductor, sin archivo, error de reproducción)
    property var state: S.newState()    // anti-solapado; ver sounds.js

    readonly property bool busy: playProc.running || resolve.running

    function label(name) { return S.EVENTS[name] ? S.EVENTS[name].label : name; }

    // Reproduce un evento. force = true cuando lo pide la página de Ajustes (ignora activación y No molestar).
    function play(name, force) {
        const ev = S.parseEvent(name);
        if (ev === null) {
            notice = "Evento de sonido desconocido: " + name;
            return false;
        }
        if (!force) {
            if (!adapter.enabled || !adapter.events[ev]) return false;
            if (Settings.options.dnd && !S.breaksDnd(ev)) return false;
        }
        const now = Date.now();
        const urgent = force || S.breaksDnd(ev);
        const decision = S.admit(state, ev, now, busy, urgent);
        if (decision.action === "drop") return false;

        S.record(state, ev, now);
        playProc.running = false;
        resolve.running = false;
        resolve.event = ev;
        resolve.command = ["sh", "-c", S.FIND_SCRIPT, "sh", ev].concat(themeDirs);
        resolve.running = true;
        return true;
    }

    function startPlayer(ev, file) {
        if (file === "") {
            notice = "Falta el sonido de «" + label(ev) + "» en el tema freedesktop (paquete sound-theme-freedesktop).";
            return;
        }
        if (!player) {
            notice = "No hay reproductor de sonido: instala pipewire (pw-play), pulseaudio-utils (paplay) o ffmpeg (ffplay).";
            return;
        }
        notice = "";
        playProc.command = S.playCommand(player, file, adapter.volume);
        playProc.running = true;
    }

    // Qué reproductores hay: una sola orden, con command -v (nada se instala ni se ejecuta).
    Process {
        id: probe
        command: ["sh", "-c", "for p in pw-play paplay ffplay; do command -v \"$p\" >/dev/null 2>&1 && echo \"$p\"; done; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.split("\n")) if (line.trim() !== "") found[line.trim()] = true;
                root.available = found;
            }
        }
    }

    // Busca el archivo del evento en las carpetas del tema.
    Process {
        id: resolve
        property string event: ""
        stdout: StdioCollector {
            onStreamFinished: root.startPlayer(resolve.event, text.trim())
        }
    }

    Process {
        id: playProc
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "") root.notice = "Error del reproductor: " + text.trim().split("\n").pop()
        }
    }

    FileView {
        id: file
        path: root.configPath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            else
                console.warn("[hyprintosh] sonidos: configuración ilegible:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property bool enabled: true
            property real volume: 0.6
            // "volume" va apagado por defecto: sonaría con cada pulsación de volumen.
            property var events: ({
                "login": true, "notification": true, "volume": false, "screenshot": true, "trash": true,
                "error": true, "reminder": true, "device": true, "battery-low": true, "lock": true
            })
        }
    }

    // Al arrancar la sesión (el primer arranque de la shell): sonido de inicio y sondeo de reproductores.
    Component.onCompleted: {
        probe.running = true;
        loginTimer.start();
    }

    Timer {
        id: loginTimer
        interval: 2500
        onTriggered: root.play("login", false)
    }
}
