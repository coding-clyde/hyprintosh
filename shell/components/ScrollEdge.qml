import QtQuick
import QtQuick.Effects
import qs.services

// «Scroll Edge Effect» del kit: lo que se desplaza bajo la cabecera se desenfoca y se funde con el fondo.
// Colócalo en el borde superior de `source` (un Flickable hermano), con la altura de la zona de desenfoque.
Item {
    id: root
    required property Item source
    property color tint: Theme.windowBg

    ShaderEffectSource {
        id: snap
        width: root.width
        height: root.height
        visible: false
        live: true
        sourceItem: root.source
        sourceRect: {
            const p = root.mapToItem(root.source, 0, 0);
            return Qt.rect(p.x, p.y, root.width, root.height);
        }
    }

    MultiEffect {
        anchors.fill: parent
        visible: !Settings.options.reduceTransparency
        source: snap
        blurEnabled: true
        blur: 1.0
        blurMax: 32
        maskEnabled: true
        maskSource: fade
    }

    Item {
        id: fade
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "black" }
                GradientStop { position: 0.6; color: "#99000000" }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    // Velo del color de fondo: da legibilidad al título y se funde con el contenido en reposo.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(root.tint, 0.88) }
            GradientStop { position: 0.55; color: Qt.alpha(root.tint, 0.55) }
            GradientStop { position: 1.0; color: Qt.alpha(root.tint, 0) }
        }
    }
}
