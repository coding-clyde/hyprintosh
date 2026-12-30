pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

// Ventanas reales de Hyprland, de la más reciente a la más antigua.
Singleton {
    // Las ventanas propias de Quickshell comparten la clase "org.quickshell";
    // se distinguen por su título, que es el nombre que se muestra.
    readonly property var shellApps: ({
        "Ajustes": { app: "settings", icon: "preferences-system" },
        "Finder": { app: "finder", icon: "org.kde.dolphin" },
        "Notas": { app: "notes", icon: "accessories-text-editor" },
        "Galería": { app: "gallery", icon: "folder-pictures" },
        "Visor": { app: "pdf", icon: "application-pdf" },
        "Monitor de actividad": { app: "activity", icon: "utilities-system-monitor" },
        "Atajos": { app: "shortcuts", icon: "preferences-desktop-keyboard-shortcuts" },
        "Calculadora": { app: "calc", icon: "accessories-calculator" },
        "Reloj": { app: "clock", icon: "preferences-system-time" },
        "Emoji": { app: "emoji", icon: "face-smile" },
        "Fuentes": { app: "fonts", icon: "preferences-desktop-font" },
        "Discos": { app: "disks", icon: "drive-harddisk" },
        "Fondos": { app: "wallpapers", icon: "preferences-desktop-wallpaper" },
        "Vista rápida": { app: "", icon: "image-x-generic" }
    })

    // Devuelve { name, id, icon } para ventanas propias de Hyprintosh, o null.
    // "id" es el de su lanzador .desktop; el icono sale de él si está instalado.
    function shellIdentity(o) {
        if (o.class !== "org.quickshell")
            return null;
        const name = o.title || "";
        const app = shellApps[name];
        const id = app && app.app ? "hyprintosh-" + app.app : "";
        const entry = id ? DesktopEntries.byId(id) : null;
        return { name: name, id: id, icon: entry?.icon || (app ? app.icon : "application-x-executable") };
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
                appName: sh ? sh.name : (e?.name || o.class),   // da la inicial si falta el icono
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

    // La ventana con el teclado, o null. Hyprland avisa con «activewindowv2» vacío cuando no queda ninguna
    // (se minimiza la última o el espacio está vacío) y Quickshell lo ignora: seguiría dando la anterior.
    property bool noFocus: false
    readonly property var active: noFocus ? null : Hyprland.activeToplevel
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activewindowv2")
                noFocus = event.data === "";
        }
    }

    // Ventana propia de Hyprintosh con ese título, o undefined.
    function shellWindow(title) { return list.find(w => w.cls === "shell:" + title) }

    // Trae al frente una ventana propia ya creada (minimizada, detrás o en otro espacio):
    // marcarla otra vez como abierta no la movía y parecía que no pasaba nada.
    function present(title) {
        const w = shellWindow(title);
        if (w) activate(w);
    }

    // Enfoca la ventana; si estaba minimizada, la trae al espacio de trabajo actual.
    function activate(w) {
        if (w.hidden)
            Hypr.dispatch("movetoworkspacesilent " + Hyprland.focusedWorkspace.id + ",address:" + w.addr);
        Hypr.dispatch("focuswindow address:" + w.addr);
    }
}
