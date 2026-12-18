pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs.services
import "automations.js" as M
import "actions.js" as A

// Automatizaciones en ~/.config/hyprintosh/automations.json. La decisión de disparo está en automations.js (probada).
// Sondeos: cargador (UPower), Wi-Fi (nmcli cada 15 s), ventanas abiertas (hyprctl -j clients cada 5 s),
// dispositivos KDE Connect (cambios de KdeConnect.devices) y hora (evaluación cada 20 s).
// La primera lectura es una línea base: 15 s tras arrancar se empieza a comparar, para no disparar por lo que ya estaba.
Singleton {
    id: root

    readonly property alias options: adapter
    readonly property string filePath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
        + "/hyprintosh/automations.json"

    // Lista normalizada (las entradas que no son objetos se descartan).
    readonly property var items: (Array.isArray(adapter.items) ? adapter.items : []).map(x => M.normalize(x)).filter(a => a !== null)

    property bool loaded: false
    property bool settled: false
    property var state: M.initialState()
    property string wifiSsid: ""
    property var classes: []
    property string notice: ""

    FileView {
        path: root.filePath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.loaded = true
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) { writeAdapter(); root.loaded = true; }
            else console.warn("[hyprintosh] automatizaciones ilegibles:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property var items: []
        }
    }

    function byId(id) { return items.find(a => a.id === id) || null; }
    function byName(name) {
        const n = String(name || "").trim().toLowerCase();
        return items.find(a => a.nombre.toLowerCase() === n) || null;
    }

    // Solo los campos del modelo (sin el marcador interno trigValid).
    function clean(a) { return { id: a.id, nombre: a.nombre, icono: a.icono, disparador: a.disparador, acciones: a.acciones }; }

    // Guarda o sustituye una automatización. Devuelve null si va bien o el mensaje de error.
    function upsert(auto) {
        const err = M.validate(auto, A.validateList);
        if (err) return err;
        const list = items.map(clean);
        const i = list.findIndex(a => a.id === auto.id);
        if (i >= 0) list[i] = clean(auto);
        else list.push(clean(Object.assign({}, auto, { id: M.newId(Date.now(), list.map(a => a.id)) })));
        adapter.items = list;
        return null;
    }

    function remove(id) { adapter.items = items.filter(a => a.id !== id).map(clean); }

    function move(id, dir) {
        const i = items.findIndex(a => a.id === id);
        if (i >= 0) adapter.items = M.move(items, i, dir).map(clean);
    }

    // Botón "Probar". Devuelve false si no se puede (con el motivo en Actions.status).
    function runNow(id) {
        const a = byId(id);
        if (!a) return false;
        notice = "Probando «" + a.nombre + "»";
        return Actions.run(a.acciones, a.nombre);
    }

    function dateKey(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    }

    function evaluate() {
        if (!loaded || !settled) return;
        const d = new Date();
        const now = { hour: d.getHours(), minute: d.getMinutes(), weekday: ((d.getDay() + 6) % 7) + 1, dateKey: dateKey(d) };
        const env = {
            ac: !UPower.onBattery,
            ssid: wifiSsid,
            classes: classes,
            devices: KdeConnect.devices.filter(x => x.paired && x.reachable).map(x => x.name)
        };
        const r = M.evaluate(items, state, env, now);
        state = r.state;
        r.fire.forEach(a => {
            if (Actions.running) notice = "«" + a.nombre + "» omitida: hay otra secuencia en curso";
            else { notice = "Ejecutando «" + a.nombre + "»"; Actions.run(a.acciones, a.nombre); }
        });
    }

    // Tras la línea base (15 s) se evalúa; luego, cada 20 s (para la hora) y al cambiar los sondeos.
    Timer { id: settle; interval: 15000; running: true; onTriggered: { root.settled = true; root.evaluate(); } }
    Timer { interval: 20000; running: true; repeat: true; onTriggered: root.evaluate() }

    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!apps.running) apps.running = true
    }
    Timer {
        interval: 15000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!wifi.running) wifi.running = true
    }

    Process {
        id: apps
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: { root.classes = M.parseClasses(text); root.evaluate(); }
        }
    }

    Process {
        id: wifi
        command: ["nmcli", "-t", "-f", "ACTIVE,SSID", "dev", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: { root.wifiSsid = M.parseWifi(text); root.evaluate(); }
        }
    }

    Connections {
        target: KdeConnect
        function onDevicesChanged() { root.evaluate(); }
    }

    Connections {
        target: UPower
        function onOnBatteryChanged() { root.evaluate(); }
    }
}
