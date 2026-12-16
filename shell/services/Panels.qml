pragma Singleton

import Quickshell
import QtQuick

// Un solo panel abierto a la vez: notifications, launchpad, session, clipboard,
// calendar, screenshot, missioncontrol.
Singleton {
    property string current: ""

    function toggle(name) {
        const was = current === name;
        Spotlight.close();
        ControlCenter.close();
        current = was ? "" : name;
    }
    function close() { current = "" }
}
