import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Una esquina activa de una pantalla (2 px). Se dispara al quedarse el puntero ~0,35 s.
PanelWindow {
    id: win
    property string corner: "tl"             // tl, tr, bl o br
    property bool armed: true
    required property var modelData
    screen: modelData

    implicitWidth: 2
    implicitHeight: 2
    color: "transparent"
    exclusiveZone: 0
    WlrLayershell.namespace: "hyprintosh_hotcorner"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: corner[0] === "t"
        bottom: corner[0] === "b"
        left: corner[1] === "l"
        right: corner[1] === "r"
    }

    readonly property string action: Settings.options.hotCorners[corner] ?? ""

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: { if (win.action !== "" && win.armed) dwell.restart() }
        onExited: { dwell.stop(); win.armed = true }
    }

    Timer {
        id: dwell
        interval: 350
        onTriggered: { win.armed = false; CornerActions.run(win.action) }
    }
}
