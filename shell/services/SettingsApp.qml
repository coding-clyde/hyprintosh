pragma Singleton

import Quickshell
import QtQuick

// Estado de la ventana de Ajustes del Sistema. "page" es el archivo de la página (p. ej. "Wallpaper.qml").
Singleton {
    property bool open: false
    property string page: "Appearance.qml"

    function show(file) {
        if (file !== undefined)
            page = file;
        open = true;
    }
    function toggle() { open = !open }
}
