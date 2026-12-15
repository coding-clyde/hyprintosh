pragma Singleton

import Quickshell
import QtQuick

// Estado de la ventana de Ajustes del Sistema.
Singleton {
    property bool open: false
    property int page: 0

    function show(index) {
        if (index !== undefined)
            page = index;
        open = true;
    }
    function toggle() { open = !open }
}
