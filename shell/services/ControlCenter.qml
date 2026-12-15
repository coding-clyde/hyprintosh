pragma Singleton

import Quickshell
import QtQuick

Singleton {
    property bool open: false

    function toggle() {
        if (!open) {
            System.refresh();
            Network.refresh();
        }
        open = !open;
    }
    function close() { open = false }
}
