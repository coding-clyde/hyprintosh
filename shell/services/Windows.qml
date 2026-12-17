pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

// Ventanas reales de Hyprland, de la más reciente a la más antigua.
Singleton {
    // Las ventanas propias de Quickshell comparten la clase "org.quickshell";
    // se distinguen por su título, que es el nombre que se muestra.
    readonly property var shellApps: ({
        "Ajustes": "preferences-system",
        "Finder": "system-file-manager",
        "Notas": "accessories-text-editor",
        "Galería": "folder-pictures",
        "Visor": "application-pdf",
        "Monitor de actividad": "utilities-system-monitor",
        "Vista rápida": "image-x-generic"
    })

    // Devuelve { name, icon } para ventanas propias de Hyprintosh, o null.
    function shellIdentity(o) {
        if (o.class !== "org.quickshell")
            return null;
        const name = o.title || "";
        return { name: name, icon: shellApps[name] ?? "application-x-executable" };
    }

    readonly property var list: {
        const out = [];
        for (const t of Hyprland.toplevels.values) {
            const o = t.lastIpcObject;
            if (!o || !o.class || o.mapped === false)
                continue;
            const sh = shellIdentity(o);
            const e = DesktopEntries.heuristicLookup(o.class);
            const wsName = o.workspace ? o.workspace.name : "";
            out.push({
                addr: o.address,
                title: sh ? sh.name : (o.title || o.class),
                cls: sh ? "shell:" + sh.name : o.class,
                ws: o.workspace ? o.workspace.id : 0,
                hidden: wsName === "special:minimized",
                stage: wsName === "special:stage",
                wsName: wsName,
                focus: o.focusHistoryID ?? 999,
                icon: sh ? sh.icon : (e ? e.icon : o.class.toLowerCase())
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
