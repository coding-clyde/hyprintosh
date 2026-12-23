import QtQuick
import qs.services

// Canto del Liquid Glass (shaders/glassedge.frag): línea de luz, resplandor interior y grosor.
// No captura nada ni usa capas: sirve igual en una ventana que en un botón.
ShaderEffect {
    property real radius: Theme.radiusWindow
    property real strength: 1
    property real depthPx: Math.max(3, Math.min(16, Math.min(width, height) * 0.3))

    property size size: Qt.size(width, height)
    property real dark: Theme.dark ? 1 : 0

    enabled: false
    opacity: strength
    fragmentShader: Qt.resolvedUrl("../shaders/glassedge.frag.qsb")
}
