import QtQuick
import qs.services

// Zona de arrastre de las ventanas propias (no llevan barra de hyprbars): arrastrar mueve la ventana
// y el doble clic alterna Monocle. Ponla detrás de los controles.
Item {
    id: root
    property var window

    DragHandler {
        target: null
        // startSystemMove no existe en versiones antiguas de Quickshell: ahí se mueve con Super + arrastrar.
        onActiveChanged: if (active && root.window && root.window.startSystemMove) root.window.startSystemMove()
    }
    TapHandler { onDoubleTapped: Hypr.dispatch("fullscreen 1") }
}
