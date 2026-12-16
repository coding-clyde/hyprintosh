import QtQuick
import qs.services

// Cristal líquido de un control. Refracta, desenfoca y dispersa el contenido real de `backdrop`
// (un Item hermano que NO contenga a la lente) con un perfil de lente convexa.
// Shader: shaders/glasslens.frag (compilado a .qsb con scripts/build-shaders.sh).
Item {
    id: root

    required property Item backdrop
    property real radius: Math.min(width, height) / 2
    property real bezel: Math.min(width, height) * 0.3
    property real refraction: 0.8
    property real dispersion: 0.25
    property real blur: 0.15
    property real specular: 0.9
    property real fresnel: 0.7
    property real lightAngle: 330
    property color tint: Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.22)
    // Sigue la posición de la lente cada fotograma (para controles que se animan o desplazan).
    property bool tracking: false

    property rect region: Qt.rect(0, 0, 1, 1)

    function sync() {
        if (!backdrop || width <= 0 || height <= 0)
            return;
        const p = mapToItem(backdrop, 0, 0);
        region = Qt.rect(p.x, p.y, width, height);
    }

    onXChanged: sync()
    onYChanged: sync()
    onWidthChanged: sync()
    onHeightChanged: sync()
    onBackdropChanged: sync()
    Component.onCompleted: sync()

    FrameAnimation {
        running: root.tracking && root.visible
        onTriggered: root.sync()
    }

    ShaderEffectSource {
        id: src
        sourceItem: root.backdrop
        live: true
        mipmap: true
        hideSource: false
        visible: false
        smooth: true
    }

    ShaderEffect {
        anchors.fill: parent
        property var source: src
        property size size: Qt.size(root.width, root.height)
        property size srcSize: Qt.size(root.backdrop ? root.backdrop.width : 1, root.backdrop ? root.backdrop.height : 1)
        property rect region: root.region
        property real radius: root.radius
        property real bezel: root.bezel
        property real refraction: root.refraction
        property real dispersion: root.dispersion
        property real blur: root.blur
        property real specular: root.specular
        property real fresnel: root.fresnel
        property real lightAngle: root.lightAngle
        property real dark: Theme.dark ? 1 : 0
        property color tint: root.tint
        vertexShader: Qt.resolvedUrl("../shaders/glasslens.vert.qsb")
        fragmentShader: Qt.resolvedUrl("../shaders/glasslens.frag.qsb")
    }
}
