import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services

// Atenuación por software: capa negra translúcida que deja pasar los clics.
PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: Brightness.software && Brightness.value < 0.999

    WlrLayershell.namespace: "hyprintosh_dim"      // sin desenfoque
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 1 - Brightness.value
    }
}
