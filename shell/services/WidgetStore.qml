pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../modules/widgets/widgetTypes.js" as WT

// Instancias de widgets personalizadas en ~/.config/hyprintosh/widgets.json.
// Los cuatro widgets originales siguen en Settings.options.widgetsOn y widgetPositions.
Singleton {
    id: root

    readonly property alias options: adapter
    readonly property var instances: WT.sanitize(adapter.instances)

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hyprintosh/widgets.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
            else console.warn("[hyprintosh] widgets ilegibles:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property var instances: []
        }
    }

    function save(list) { adapter.instances = WT.sanitize(list); }

    function add(type) {
        if (!WT.isType(type) || instances.length >= 30) return null;
        const inst = WT.newInstance(type, new Date(), instances.length);
        save(instances.concat([inst]));
        return inst.id;
    }

    function remove(id) { save(instances.filter(i => i.id !== id)); }

    function update(id, patch) {
        save(instances.map(i => i.id === id ? WT.patched(i, patch) : i));
    }
}
