pragma Singleton

import Quickshell
import QtQuick
import qs.services

// Acciones de las esquinas activas. Los ids se guardan en Settings.options.hotCorners.
Singleton {
    readonly property var actions: [
        { value: "", text: "Ninguna" },
        { value: "mission", text: "Mission Control" },
        { value: "launchpad", text: "Launchpad" },
        { value: "notes", text: "Notas" },
        { value: "shortcuts", text: "Atajos" },
        { value: "shot", text: "Captura" },
        { value: "lock", text: "Bloquear" }
    ]

    function label(v) { return actions.find(a => a.value === v)?.text ?? "Ninguna" }

    function run(id) {
        switch (id) {
        case "mission": Panels.toggle("missioncontrol"); break;
        case "launchpad": Panels.toggle("launchpad"); break;
        case "notes": AppWindows.openNotes(); break;
        case "shortcuts": AppWindows.openShortcuts(); break;
        case "shot": Panels.toggle("screenshot"); break;
        case "lock": Quickshell.execDetached(["hyprlock"]); break;
        }
    }
}
