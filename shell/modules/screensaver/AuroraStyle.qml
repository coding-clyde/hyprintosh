import QtQuick

// Aurora boreal con shader propio (shell/shaders/aurora.*.qsb).
Item {
    ShaderEffect {
        id: aurora
        anchors.fill: parent
        property real time: 0
        property real intensity: 1.0
        property size size: Qt.size(width, height)
        vertexShader: Qt.resolvedUrl("../../shaders/aurora.vert.qsb")
        fragmentShader: Qt.resolvedUrl("../../shaders/aurora.frag.qsb")
    }

    // Tiempo lento y continuo (un día por ciclo, sin saltos visibles).
    NumberAnimation {
        target: aurora
        property: "time"
        from: 0
        to: 86400
        duration: 86400000
        running: true
    }
}
