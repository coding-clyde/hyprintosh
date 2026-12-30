pragma Singleton

import Quickshell
import QtQuick

// Aplicaciones ancladas al Dock, guardadas en los ajustes como ids de archivos .desktop.
Singleton {
    readonly property var defaults: ["kitty", "org.kde.dolphin", "firefox", "org.kde.kate", "btop"]

    // Solo la primera vez, y sin pisar lo que ya hubiera anclado.
    function ensureDefaults() {
        if (Settings.options.dockInit || DesktopEntries.applications.values.length === 0)
            return;
        if (Settings.options.dockPinned.length === 0)
            reset();
        else
            Settings.options.dockInit = true;
    }

    function reset() {
        const ids = [];
        for (const name of defaults) {
            const e = DesktopEntries.heuristicLookup(name);
            if (e && !ids.includes(e.id))
                ids.push(e.id);
        }
        Settings.options.dockPinned = ids;
        Settings.options.dockInit = true;
    }

    function pin(id) {
        const list = Settings.options.dockPinned.slice();
        if (!list.includes(id)) {
            list.push(id);
            Settings.options.dockPinned = list;
        }
    }

    function unpin(id) {
        Settings.options.dockPinned = Settings.options.dockPinned.filter(x => x !== id);
    }

    function move(from, to) {
        const list = Settings.options.dockPinned.slice();
        to = Math.max(0, Math.min(list.length - 1, to));
        if (from === to)
            return;
        list.splice(to, 0, list.splice(from, 1)[0]);
        Settings.options.dockPinned = list;
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { ensureDefaults() }
    }

    Component.onCompleted: ensureDefaults()
}
