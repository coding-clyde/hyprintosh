import QtQuick
import qs.components
import qs.services

// Parte alta de una barra lateral: semáforos y arrastre de la ventana.
Item {
    id: root
    property var window

    width: parent ? parent.width : Theme.sidebarWidth
    height: Theme.sidebarTop

    DragArea { anchors.fill: parent; window: root.window }
    WindowLights {
        window: root.window
        x: 18
        anchors.verticalCenter: parent.verticalCenter
    }
}
