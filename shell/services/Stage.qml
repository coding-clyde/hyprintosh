pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

// Stage Manager sobre ventanas reales de Hyprland: solo el grupo (aplicación) activo queda visible en el
// espacio de trabajo; los demás se apartan al espacio especial "special:stage" y se muestran en la franja
// lateral. Pulsar un grupo lo trae y aparta el anterior. Desactivarlo devuelve todas las ventanas.
Singleton {
    id: root

    readonly property bool enabled: Settings.options.stageManager
    // Misma clave que Windows.list.cls: las ventanas propias de Quickshell son "shell:<nombre>".
    readonly property string activeClass: {
        const o = Hyprland.activeToplevel?.lastIpcObject;
        if (!o) return "";
        const sh = Windows.shellIdentity(o);
        return sh ? "shell:" + sh.name : (o.class ?? "");
    }

    // Grupos apartados: [{ cls, icon, title, wins }]
    readonly property var groups: {
        const m = {}, out = [];
        for (const w of Windows.list) {
            if (!w.stage) continue;
            if (!m[w.cls]) { m[w.cls] = { cls: w.cls, icon: w.icon, title: w.title, wins: [] }; out.push(m[w.cls]); }
            m[w.cls].wins.push(w);
        }
        return out;
    }

    function toggle() { Settings.options.stageManager = !Settings.options.stageManager }

    // Aparta las ventanas del espacio de trabajo actual que no son del grupo activo.
    function organize() {
        if (!enabled || activeClass === "") return;
        const ws = Hyprland.focusedWorkspace?.id;
        for (const w of Windows.list) {
            if (w.ws === ws && w.cls !== activeClass && !w.hidden && !w.stage)
                Hypr.dispatch("movetoworkspacesilent special:stage,address:" + w.addr);
        }
    }

    // Trae un grupo al espacio de trabajo actual; al enfocarlo, organize() aparta el anterior.
    function bring(group) {
        const ws = Hyprland.focusedWorkspace?.id;
        for (const w of group.wins)
            Hypr.dispatch("movetoworkspacesilent " + ws + ",address:" + w.addr);
        Hypr.dispatch("focuswindow address:" + group.wins[0].addr);
    }

    // Al desactivarlo, todas las ventanas apartadas vuelven al espacio de trabajo actual.
    function releaseAll() {
        const ws = Hyprland.focusedWorkspace?.id;
        for (const w of Windows.list)
            if (w.stage) Hypr.dispatch("movetoworkspacesilent " + ws + ",address:" + w.addr);
    }

    onEnabledChanged: {
        if (enabled) { Windows.refresh(); settle.restart(); }
        else releaseAll();
    }

    Timer { id: settle; interval: 200; onTriggered: { Windows.refresh(); root.organize(); } }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!root.enabled) return;
            const n = event.name;
            if (n === "activewindowv2" || n === "openwindow" || n === "closewindow" || n === "movewindowv2" || n === "workspacev2")
                settle.restart();
        }
    }
}
