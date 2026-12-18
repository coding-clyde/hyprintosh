pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import QtQuick
import qs.services
import "actions.js" as A

// Ejecutor secuencial y asíncrono de acciones (Shortcuts y Asistente). Vocabulario y validación en actions.js.
// Reglas: argv siempre; la única excepción es "command" con "shell" activado, que el usuario marca y el
// asistente confirma siempre. Antes de usar una herramienta externa se comprueba con `command -v`.
// Un fallo detiene la secuencia y se muestra en `status`; nada falla en silencio salvo lo que se lanza
// en segundo plano (execDetached), que no devuelve código de salida.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property int maxSteps: 200

    property bool running: false
    property string label: ""
    property string status: ""          // progreso o último error legible
    property var queue: []
    property int pos: 0
    property var okCb: null              // qué hacer si el proceso en curso termina bien

    // Paquete que aporta cada herramienta (para el mensaje de "falta").
    readonly property var toolHints: ({
        "wpctl": "wireplumber", "brightnessctl": "brightnessctl", "notify-send": "libnotify",
        "xdg-open": "xdg-utils", "gtk-launch": "gtk3", "powerprofilesctl": "power-profiles-daemon",
        "qs": "quickshell", "sh": "coreutils"
    })

    signal finished(bool ok, string message)

    // Lanza una lista validada. Devuelve false si no se pudo empezar (con el motivo en status).
    function run(list, name) {
        if (running) { status = "Ya hay acciones en curso"; return false; }
        if (!Array.isArray(list) || list.length === 0) { status = "No hay acciones que ejecutar"; return false; }
        const errs = A.validateList(list);
        if (errs.length > 0) {
            status = errs[0].index >= 0 ? "Acción " + (errs[0].index + 1) + ": " + errs[0].error : errs[0].error;
            return false;
        }
        queue = JSON.parse(JSON.stringify(list));
        pos = 0;
        label = name || "";
        running = true;
        step();
        return true;
    }

    function cancel() {
        if (!running) return;
        proc.running = false;
        probe.running = false;
        waitTimer.stop();
        finish(false, "Cancelado");
    }

    function finish(ok, message) {
        running = false;
        okCb = null;
        status = message;
        finished(ok, message);
    }

    function fail(message) { finish(false, message); }

    function done() { pos += 1; step(); }

    function step() {
        if (!running) return;
        if (queue.length > maxSteps) { fail("Demasiados pasos (¿automatización que se llama a sí misma?)"); return; }
        if (pos >= queue.length) { finish(true, "Completado"); return; }
        const a = queue[pos];
        status = (pos + 1) + "/" + queue.length + ": " + A.describe(a);

        switch (a.type) {
        case "wait":
            waitTimer.interval = Math.round(Math.max(0, Number(a.seconds)) * 1000);
            waitTimer.start();
            return;
        case "if":
            pos = A.after(queue, pos, context());
            step();
            return;
        case "automation": {
            const inner = Automations.byName(a.name);
            if (!inner) { fail("No existe la automatización «" + a.name + "»"); return; }
            const errs = A.validateList(inner.acciones);
            if (errs.length > 0) { fail("La automatización «" + a.name + "» tiene acciones no válidas"); return; }
            // Se sustituye el paso por sus acciones; el tope de pasos corta los ciclos.
            queue = queue.slice(0, pos).concat(JSON.parse(JSON.stringify(inner.acciones)), queue.slice(pos + 1));
            step();
            return;
        }
        case "command":
            if (a.shell) exec(["sh", "-c", a.cmd], !!a.wait);
            else exec(A.shellSplit(a.cmd).map(x => A.expandHome(x, home)), !!a.wait);
            return;
        case "openApp": {
            const app = a.app.trim();
            const argv = /\.desktop$/.test(app) ? ["gtk-launch", app.replace(/\.desktop$/, "")] : (A.shellSplit(app) || [app]);
            exec(argv, false);
            return;
        }
        case "openUrl": exec(["xdg-open", a.url], false); return;
        case "openFile": exec(["xdg-open", A.expandHome(a.path, home)], false); return;
        case "panel": openPanel(a.name); done(); return;
        case "notify":
            exec(["notify-send", "-u", a.urgency || "normal", "-a", "Hyprintosh", "--", a.title || "Hyprintosh", a.body || ""], true);
            return;
        case "volume": exec(["wpctl", ...volumeArgs(a)], true); return;
        case "brightness": {
            const v = Math.round(Number(a.value));
            const arg = a.mode === "set" ? v + "%" : a.mode === "up" ? "+" + v + "%" : v + "%-";
            exec(["brightnessctl", "set", arg], true);
            return;
        }
        case "dnd":
            Settings.options.dnd = a.mode === "on" ? true : a.mode === "off" ? false : !Settings.options.dnd;
            done();
            return;
        case "mode": GameMode.set(a.name); done(); return;
        case "theme":
            Theme.setDark(a.mode === "dark" ? true : a.mode === "light" ? false : !Theme.dark);
            done();
            return;
        case "profile":
            if (!Profiles.apply(a.name)) { fail("No existe el perfil «" + a.name + "»"); return; }
            done();
            return;
        case "snap": Snap.snap(a.position); done(); return;
        case "wallpaper": {
            const file = A.expandHome(a.file, home);
            exec(["sh", "-c", 'test -f "$1"', "sh", file], true, function () {
                Wallpapers.assign(a.target, file);
                done();
            });
            return;
        }
        case "media": {
            if (!Media.player) { fail("No hay ningún reproductor de medios activo"); return; }
            if (a.cmd === "toggle") Media.toggle();
            else if (a.cmd === "pause") Media.pause();
            else if (a.cmd === "next") Media.next();
            else Media.previous();
            done();
            return;
        }
        case "sound": Sounds.play(a.event); done(); return;
        case "kdeText": {
            if (!KdeConnect.available) { fail("KDE Connect no está disponible (¿kdeconnect-cli instalado y en marcha?)"); return; }
            const dev = A.pickDevice(KdeConnect.devices, a.device);
            if (!dev) { fail("No hay dispositivo emparejado y alcanzable" + (a.device ? " con «" + a.device + "»" : "")); return; }
            KdeConnect.sendText(dev.id, a.text);
            done();
            return;
        }
        case "power": exec(["powerprofilesctl", "set", a.profile], true); return;
        case "lock": exec(["qs", "-c", "hyprintosh", "ipc", "call", "session", "lock"], false); return;
        default:
            fail("Acción no soportada: " + a.type);
        }
    }

    function openPanel(name) {
        switch (name) {
        case "finder": AppWindows.openFinder(""); break;
        case "gallery": AppWindows.openGallery(""); break;
        case "notes": AppWindows.openNotes(""); break;
        case "settings": SettingsApp.toggle(); break;
        case "activity": ActivityMonitor.toggle(); break;
        case "spotlight": Spotlight.toggle(); break;
        case "controlcenter": ControlCenter.toggle(); break;
        default: Panels.toggle(name);
        }
    }

    function volumeArgs(a) {
        const sink = "@DEFAULT_AUDIO_SINK@";
        const v = Math.round(Number(a.value));
        switch (a.mode) {
        case "set": return ["set-volume", sink, v + "%"];
        case "up": return ["set-volume", sink, v + "%+"];
        case "down": return ["set-volume", sink, v + "%-"];
        case "mute": return ["set-mute", sink, "1"];
        case "unmute": return ["set-mute", sink, "0"];
        default: return ["set-mute", sink, "toggle"];
        }
    }

    // Condiciones: se leen en el momento de evaluar el "si".
    function context() {
        const d = new Date();
        const bat = UPower.displayDevice;
        const top = Hyprland.activeToplevel;
        return {
            onBattery: UPower.onBattery,
            batteryPct: bat && bat.isLaptopBattery ? Math.round(bat.percentage * 100) : -1,
            hour: d.getHours(),
            minute: d.getMinutes(),
            weekday: ((d.getDay() + 6) % 7) + 1,
            dnd: Settings.options.dnd,
            mode: GameMode.mode,
            ssid: Network.wifi ? Network.connection : "",
            activeClass: top && top.lastIpcObject ? (top.lastIpcObject.class || "") : ""
        };
    }

    // Comprueba que la herramienta existe; luego ejecuta. awaited: espera el código de salida.
    // ok: callback si todo va bien (por defecto avanza al siguiente paso).
    function exec(argv, awaited, ok) {
        const tool = argv[0];
        const next = ok || done;
        probe.tool = tool;
        probe.after = function () {
            if (!awaited) {
                Quickshell.execDetached(argv);
                next();
                return;
            }
            okCb = next;
            proc.command = argv;
            proc.running = true;
        };
        probe.command = ["sh", "-c", 'command -v "$1" >/dev/null 2>&1', "sh", tool];
        probe.running = true;
    }

    Process {
        id: probe
        property string tool: ""
        property var after: null
        onExited: code => {
            const cb = probe.after;
            probe.after = null;
            if (code === 0) cb();
            else {
                const hint = root.toolHints[probe.tool];
                root.fail("Falta la herramienta «" + probe.tool + "»" + (hint ? ". Instálala (paquete " + hint + ")." : "."));
            }
        }
    }

    Process {
        id: proc
        stderr: StdioCollector { id: errText }
        onExited: code => {
            if (!root.running) return;
            if (code === 0) {
                const cb = root.okCb;
                root.okCb = null;
                if (cb) cb();
            } else {
                const msg = errText.text.trim();
                root.fail("Falló «" + proc.command[0] + "» (código " + code + ")" + (msg !== "" ? ": " + msg : ""));
            }
        }
    }

    Timer {
        id: waitTimer
        repeat: false
        onTriggered: root.done()
    }
}
