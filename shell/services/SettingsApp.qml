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
        Windows.present("Ajustes");
    }
    // Minimizada no se cierra: se trae al frente.
    function toggle() {
        if (open && Windows.shellWindow("Ajustes")?.hidden) Windows.present("Ajustes");
        else open = !open;
    }
}
