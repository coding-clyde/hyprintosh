import Quickshell.Hyprland
import QtQuick
import qs.components
import qs.services

// Semáforos dentro de la ventana, grises cuando no tiene el foco.
Stoplights {
    property var window
    active: Windows.active?.title === window?.title
}
