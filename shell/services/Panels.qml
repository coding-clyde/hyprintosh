pragma Singleton

import Quickshell
import QtQuick

// Un solo panel abierto a la vez: notifications, launchpad, clipboard,
// calendar, screenshot, missioncontrol.
Singleton {
    property string current: ""

    // El menú del sistema (logo de la barra) lo abre la barra del monitor enfocado.
    signal systemMenuRequested()
    function systemMenu() {
        Spotlight.close();
        ControlCenter.close();
        current = "";
        systemMenuRequested();
    }

    function toggle(name) {
        const was = current === name;
        Spotlight.close();
        ControlCenter.close();
        current = was ? "" : name;
    }
    function close() { current = "" }
}
