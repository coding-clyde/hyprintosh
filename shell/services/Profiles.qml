pragma Singleton

import Quickshell
import QtQuick
import "profiles.js" as P

// Perfiles de escritorio: guardan tema, fondos, Dock, widgets, fuente y barra, y los restauran con un clic.
// Se almacenan en ~/.config/hyprintosh/settings.json (clave "profiles"), así que también viajan con tus ajustes.
Singleton {
    id: root

    readonly property var all: Settings.options.profiles || ({})
    readonly property var names: Object.keys(all).sort()
    readonly property string active: Settings.options.activeProfile

    function save(name) {
        name = (name || "").trim();
        if (!P.validName(name)) return false;
        const next = Object.assign({}, all);
        next[name] = P.snapshot(Settings.options);
        Settings.options.profiles = next;
        Settings.options.activeProfile = name;
        return true;
    }

    function apply(name) {
        const p = P.sanitize(all[name]);
        if (Object.keys(p).length === 0) return false;
        for (const k of Object.keys(p)) {
            if (k === "darkMode") continue;
            Settings.options[k] = p[k];
        }
        if (p.darkMode !== undefined) Theme.setDark(p.darkMode);
        Settings.options.activeProfile = name;
        return true;
    }

    function remove(name) {
        if (all[name] === undefined) return;
        const next = Object.assign({}, all);
        delete next[name];
        Settings.options.profiles = next;
        if (Settings.options.activeProfile === name) Settings.options.activeProfile = "";
    }
}
