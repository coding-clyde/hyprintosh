pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "power.js" as P

// Energía avanzada: lee /sys/class/power_supply cada 30 s (solo lectura, con un script fijo y la ruta como
// argumento posicional), guarda el historial en ~/.config/hyprintosh/power.json, aplica avisos y reglas
// automáticas y escribe el umbral de carga con pkexec. Si falta algo, lo dice en `notice`.
Singleton {
    id: root

    readonly property string sysPath: "/sys/class/power_supply"
    readonly property string storePath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
                                        + "/hyprintosh/power.json"
    property alias config: store

    property var supplies: []
    property var bat: null              // primera batería normalizada (ver power.js battery())
    property var plugged: null          // true, false o null si no hay fuente de red
    property string profile: ""         // perfil de energía actual (powerprofilesctl)
    property string notice: ""
    property var alertFired: ({})
    property var ruleState: ({ last: null })
    property bool critDone: false
    readonly property string estimateText: {
        if (!bat) return "";
        return P.formatDuration(P.estimateSeconds(bat.nowWh, bat.fullWh, bat.powerW, bat.status));
    }

    FileView {
        path: root.storePath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            else
                console.warn("[hyprintosh] power.json ilegible:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: store
            property var history: []             // { t (ms), pct, status }, últimas 24 h, una muestra cada 5 min
            property int savePct: 20             // 0 = desactivado
            property bool perfOnPlug: false
            property bool alerts: true
            property int critPct: 3
            property string criticalAction: "notify"   // notify | suspend | poweroff | none
        }
    }

    function notify(title, body, urgency) {
        if (System.tools["notify-send"] !== true) {
            notice = "Falta notify-send (sudo pacman -S libnotify).";
            return;
        }
        Quickshell.execDetached(["notify-send", "-a", "Hyprintosh", "-u", urgency, title, body]);
    }

    function ingest(text) {
        const s = P.parseSupplies(text);
        supplies = s;
        plugged = P.plugged(s);
        const bats = s.map(x => P.battery(x)).filter(b => b !== null);
        bat = bats.length > 0 ? bats[0] : null;
        if (!bat)
            return;
        const now = Date.now();
        const last = store.history.length > 0 ? store.history[store.history.length - 1] : null;
        if (bat.percent !== null && (last === null || now - last.t >= 300000))
            store.history = P.appendHistory(store.history, { t: now, pct: bat.percent, status: bat.status }, now, 86400000, 600);
        if (store.alerts && bat.percent !== null) {
            const r = P.checkAlerts(bat.percent, bat.status, alertFired);
            alertFired = r.fired;
            if (r.fire !== null)
                notify("Batería al " + r.fire + " %", "Conecta el cargador o guarda tu trabajo.", r.fire <= 5 ? "critical" : "normal");
        }
        const pr = P.profileRule({ percent: bat.percent, plugged: plugged, savePct: store.savePct, perfOnPlug: store.perfOnPlug }, ruleState);
        ruleState = { last: pr.last };
        if (pr.profile !== null)
            setProfile(pr.profile);
        const c = P.critical(bat.percent, bat.status, store.critPct, critDone);
        critDone = c.done;
        if (c.run && store.criticalAction !== "none") {
            notify("Batería crítica", "Carga al " + bat.percent + " %.", "critical");
            if (store.criticalAction === "suspend") Quickshell.execDetached(["systemctl", "suspend"]);
            else if (store.criticalAction === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"]);
        }
    }

    // Perfil con powerprofilesctl (argv). Valida el nombre antes.
    function setProfile(name) {
        const p = P.validProfile(name);
        if (p === null) return;
        profileSet.command = ["powerprofilesctl", "set", p];
        profileSet.running = true;
    }

    // Umbral de carga: escribe con pkexec y sh con el valor y la ruta como parámetros posicionales.
    function setThreshold(value) {
        const n = P.validThreshold(value);
        if (n === null || bat === null) { notice = "Umbral no válido."; return; }
        const path = P.thresholdPath(sysPath + "/" + bat.name + "/charge_control_end_threshold");
        if (path === null) { notice = "Ruta de umbral no válida."; return; }
        thresholdSet.command = ["pkexec", "sh", "-c", 'printf "%s" "$1" > "$2"', "sh", String(n), path];
        thresholdSet.running = true;
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!read.running) read.running = true
    }

    // Lectura de sysfs: script fijo; la ruta llega como $1.
    Process {
        id: read
        command: ["sh", "-c", P.SCRIPT, "sh", root.sysPath]
        stdout: StdioCollector {
            onStreamFinished: root.ingest(text)
        }
    }

    Process {
        id: readProfile
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector {
            onStreamFinished: root.profile = text.trim()
        }
        onExited: code => { if (code !== 0) root.notice = "No hay power-profiles-daemon (powerprofilesctl)."; }
    }

    Process {
        id: profileSet
        onExited: code => {
            if (code !== 0) root.notice = "No se pudo cambiar el perfil de energía.";
            readProfile.running = true;
        }
    }

    Process {
        id: thresholdSet
        onExited: code => {
            if (code === 0) root.notice = "Umbral aplicado. Se verifica en la siguiente lectura.";
            else if (code === 126 || code === 127) root.notice = "No se autorizó el cambio (pkexec).";
            else root.notice = "No se pudo escribir el umbral (código " + code + ").";
            read.running = true;
        }
    }

    Component.onCompleted: readProfile.running = true
}
