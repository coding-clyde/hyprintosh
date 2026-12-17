pragma Singleton

import Quickshell
import QtQuick

// Atajos de Hyprintosh (estilo app Atajos de Apple): cada atajo tiene una lista de acciones
// que se ejecutan en orden, un nombre y, opcionalmente, una combinación de teclas.
// Se guardan en Ajustes (workflows). Las combinaciones se escriben en
// ~/.config/hypr/config/hyprintosh-shortcuts.lua y Hyprland recarga la configuración.
Singleton {
    id: root

    // Tipos de acción: valor que espera cada uno
    readonly property var types: [
        { value: "app", text: "Abrir app" },        // id del .desktop, p. ej. firefox.desktop
        { value: "cmd", text: "Comando" },          // comando de shell
        { value: "notify", text: "Notificar" },     // texto del aviso
        { value: "toggle", text: "Alternar ajuste" }, // nombre de un ajuste booleano
        { value: "shot", text: "Captura" }          // screen | window | region
    ]
    // Solo estos ajustes booleanos se pueden alternar desde un atajo.
    readonly property var toggles: ["dnd", "performanceMode", "liquidGlass", "reduceTransparency", "highContrast", "reduceMotion", "darkMode"]

    readonly property var list: Settings.options.workflows ?? []

    function newId() { return "w" + Date.now().toString(36) + Math.floor(Math.random() * 1000).toString(36) }

    function add() {
        const w = { id: newId(), name: "Atajo nuevo", key: "", actions: [] };
        Settings.options.workflows = list.concat([w]);
        return w.id;
    }

    function update(id, patch) {
        Settings.options.workflows = list.map(w => w.id === id ? Object.assign({}, w, patch) : w);
        writeKeys();
    }

    function remove(id) {
        Settings.options.workflows = list.filter(w => w.id !== id);
        writeKeys();
    }

    function find(id) { return list.find(w => w.id === id) ?? null }

    // Acciones: se ejecutan una tras otra, con una pausa corta entre ellas.
    property var queue: []
    function runById(id) {
        const w = find(id);
        if (!w || w.actions.length === 0) return;
        queue = queue.concat(w.actions);
        pump.running = true;
    }

    Timer {
        id: pump
        interval: 200
        repeat: true
        onTriggered: {
            if (root.queue.length === 0) { pump.running = false; return; }
            const a = root.queue[0];
            root.queue = root.queue.slice(1);
            root.perform(a);
            if (root.queue.length === 0) pump.running = false;
        }
    }

    function perform(a) {
        switch (a.type) {
        case "app": DesktopEntries.byId(a.value)?.execute(); break;
        case "cmd": Quickshell.execDetached(["sh", "-c", a.value]); break;
        case "notify": Quickshell.execDetached(["notify-send", "Atajos", a.value]); break;
        case "toggle":
            if (toggles.indexOf(a.value) >= 0) Settings.options[a.value] = !Settings.options[a.value];
            break;
        case "shot": Screenshot.capture(["screen", "window", "region"].indexOf(a.value) >= 0 ? a.value : "screen"); break;
        }
    }

    // Escribe las combinaciones de teclas. Solo entran claves válidas y ids alfanuméricos.
    function writeKeys() {
        const lines = ["-- Generado por Hyprintosh (app Atajos). No editar a mano.", ""];
        for (const w of list) {
            if (!/^[A-Za-z0-9 +]+$/.test(w.key ?? "") || !/^[A-Za-z0-9]+$/.test(w.id)) continue;
            const keys = w.key.trim();
            lines.push('pcall(hl.unbind, "' + keys + '")');
            lines.push('hl.bind("' + keys + '", hl.dsp.exec_cmd("qs -c hyprintosh ipc call shortcuts run ' + w.id + '"))');
        }
        Quickshell.execDetached(["sh", "-c", keyScript, "sh", lines.join("\n") + "\n"]);
    }

    readonly property string keyScript: 'f="$HOME/.config/hypr/config/hyprintosh-shortcuts.lua"; mkdir -p "$(dirname "$f")"; printf "%s" "$1" > "$f.tmp" && mv "$f.tmp" "$f"; hyprctl reload >/dev/null 2>&1 || true'

}
