import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Atajos reales: se leen de Hyprland con `hyprctl binds -j`.
Column {
    id: page
    spacing: 16

    property var binds: []
    property string filter: ""

    function combo(b) {
        const names = [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]];
        const parts = names.filter(n => b.modmask & n[0]).map(n => n[1]);
        parts.push(b.key || (b.keycode > 0 ? "code:" + b.keycode : "?"));
        return parts.join(" + ");
    }

    function action(b) {
        if (b.description)
            return b.description;
        return b.dispatcher + (b.arg ? " " + b.arg : "");
    }

    readonly property var visibleBinds: binds.filter(b => {
        const f = filter.trim().toLowerCase();
        return f === "" || (combo(b) + " " + action(b)).toLowerCase().includes(f);
    })

    Process {
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.binds = JSON.parse(text);
                } catch (e) {
                    page.binds = [];
                }
            }
        }
    }

    GlassField {
        width: parent.width
        placeholder: "Buscar atajo o acción"
        onTextChanged: page.filter = text
    }

    Label {
        visible: page.binds.length === 0
        text: "No se pudieron leer los atajos (¿está Hyprland en ejecución?)."
        color: Theme.textSecondary
    }

    SettingsGroup {
        width: parent.width
        visible: page.visibleBinds.length > 0

        Repeater {
            model: page.visibleBinds
            delegate: SettingsRow {
                required property var modelData
                title: page.combo(modelData)
                subtitle: page.action(modelData)
            }
        }
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Theme.textSecondary
        text: "Lista en vivo de Hyprland. Los atajos se editan en ~/.config/hypr/config/binds.lua. Referencia documentada: docs/atajos.md."
    }
}
