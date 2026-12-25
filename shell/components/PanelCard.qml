import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

// Panel emergente de cristal. place: "right" (bajo la barra), "center" (modal) o "bottom".
// El contenido se declara como hijos directos y se coloca en una columna.
PanelWindow {
    id: win

    property var modelData
    property string name: ""
    property string place: "right"
    property real cardWidth: 360
    property bool exclusive: false
    default property alias contents: body.data

    screen: modelData
    visible: Panels.current === name && modelData?.name === Hyprland.focusedMonitor?.name

    WlrLayershell.namespace: "hyprintosh-" + name
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: !visible ? WlrKeyboardFocus.None
        : (exclusive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    anchors {
        top: place !== "bottom"
        right: place === "right" || place === "center"
        left: place === "center"
        bottom: place !== "right"
    }
    margins {
        top: place === "right" ? Settings.options.barHeight + 6 : 0
        right: place === "right" ? 8 : 0
        bottom: place === "bottom" ? 90 : 0
    }
    implicitWidth: place === "center" ? 0 : cardWidth
    implicitHeight: place === "center" ? 0 : card.height

    HyprlandFocusGrab {
        windows: [win]
        active: win.visible && win.place !== "center"
        onCleared: Panels.close()
    }

    MouseArea {
        anchors.fill: parent
        enabled: win.place === "center"
        onClicked: Panels.close()
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Panels.close()
    }

    GlassSurface {
        id: card
        radius: Math.min(Theme.radiusGlassLarge, Math.min(width, height) / 2)
        width: win.cardWidth
        height: body.implicitHeight + 28
        x: win.place === "center" ? (win.width - width) / 2 : 0
        y: win.place === "center" ? (win.height - height) * 0.4 : 0

        MouseArea { anchors.fill: parent }   // el clic dentro no cierra el panel

        PopIn {
            target: card
            shown: win.visible
            origin: win.place === "right" ? Item.TopRight : (win.place === "bottom" ? Item.Bottom : Item.Center)
        }

        Column {
            id: body
            x: 14
            y: 14
            width: card.width - 28
            spacing: 10
        }
    }
}
