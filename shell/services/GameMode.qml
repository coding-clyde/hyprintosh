pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "modes.js" as M

// Modo juego (sin animaciones, desenfoque ni sombras; cristal apagado; rendimiento máximo) y modo presentación
// (sin avisos ni suspensión). Los dos activan No molestar e inhiben el reposo; al salir se restaura todo.
Singleton {
    id: root

    property string mode: "off"
    property bool prevDnd: false
    property string prevPower: ""
    property var widgetsBackup: null

    function set(next) {
        if (!M.valid(next) || next === root.mode) return;
        const entering = next !== "off";
        const leavingToOff = next === "off";
        const p = M.plan(next);

        if (entering && root.mode === "off") {
            root.prevDnd = Settings.options.dnd;
            readPower.running = true;
        }
        for (const expr of p.lua)
            Quickshell.execDetached(["hyprctl", "eval", expr]);

        if (p.reload) Quickshell.execDetached(["hyprctl", "reload"]);

        if (p.dnd === true) Settings.options.dnd = true;
        else if (p.dnd === "restore") Settings.options.dnd = root.prevDnd;

        if (p.power && p.power !== "restore")
            Quickshell.execDetached(["powerprofilesctl", "set", p.power]);
        else if (p.power === "restore" && root.prevPower !== "")
            Quickshell.execDetached(["powerprofilesctl", "set", root.prevPower]);

        inhibit.running = p.inhibitIdle;

        if (p.hideWidgets && root.widgetsBackup === null) {
            root.widgetsBackup = JSON.parse(JSON.stringify(Settings.options.widgetsOn));
            Settings.options.widgetsOn = { clock: false, calendar: false, media: false, system: false };
        } else if (!p.hideWidgets && root.widgetsBackup !== null) {
            Settings.options.widgetsOn = root.widgetsBackup;
            root.widgetsBackup = null;
        }
        root.mode = next;
    }

    function toggle(name) { set(root.mode === name ? "off" : name); }

    // Impide la suspensión y el salvapantallas mientras el modo esté activo.
    Process {
        id: inhibit
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=Hyprintosh", "--why=Modo " + root.mode, "sleep", "infinity"]
    }

    Process {
        id: readPower
        command: ["sh", "-c", "powerprofilesctl get 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.prevPower = text.trim() }
    }

    Component.onDestruction: inhibit.running = false
}
