import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services

// Salvapantallas a pantalla completa, una ventana por monitor (capa Overlay).
// Se cierra con cualquier tecla, clic, rueda o un movimiento real del ratón.
PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: ScreenSaver.active

    WlrLayershell.namespace: "hyprintosh-screensaver"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "black"

    // Al aparecer, el compositor puede enviar un movimiento de ratón falso: se ignora un instante.
    Timer { id: grace; interval: 1500 }

    onVisibleChanged: {
        if (visible) {
            grace.restart();
            keys.forceActiveFocus();
        }
    }

    Loader {
        anchors.fill: parent
        active: win.visible
        source: ScreenSaver.config.style === "photos" ? "PhotosStyle.qml"
              : ScreenSaver.config.style === "aurora" ? "AuroraStyle.qml"
              : "ClockStyle.qml"
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            ScreenSaver.hide();
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons

        property real lastX: -1
        property real lastY: -1

        onPositionChanged: mouse => {
            const moved = lastX >= 0 && Math.abs(mouse.x - lastX) + Math.abs(mouse.y - lastY) > 6;
            lastX = mouse.x;
            lastY = mouse.y;
            if (moved && !grace.running)
                ScreenSaver.hide();
        }
        onPressed: ScreenSaver.hide()
        onWheel: ScreenSaver.hide()
    }
}
