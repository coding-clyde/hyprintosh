pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

// Ventanas reales de Hyprland, de la más reciente a la más antigua.
Singleton {
    readonly property var list: {
        const out = [];
        for (const t of Hyprland.toplevels.values) {
            const o = t.lastIpcObject;
            if (!o || !o.class || o.mapped === false)
                continue;
            const e = DesktopEntries.heuristicLookup(o.class);
            const wsName = o.workspace ? o.workspace.name : "";
            out.push({
                addr: o.address,
                title: o.title || o.class,
                cls: o.class,
                ws: o.workspace ? o.workspace.id : 0,
                hidden: wsName === "special:minimized",
                stage: wsName === "special:stage",
                wsName: wsName,
                focus: o.focusHistoryID ?? 999,
                icon: e ? e.icon : o.class.toLowerCase()
            });
        }
        return out.sort((a, b) => a.focus - b.focus);
    }

    function refresh() { Hyprland.refreshToplevels() }

    // Enfoca la ventana; si estaba minimizada, la trae al espacio de trabajo actual.
    function activate(w) {
        if (w.hidden)
            Hypr.dispatch("movetoworkspacesilent " + Hyprland.focusedWorkspace.id + ",address:" + w.addr);
        Hypr.dispatch("focuswindow address:" + w.addr);
    }
}
