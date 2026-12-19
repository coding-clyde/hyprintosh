import QtQuick
import QtQuick.Effects
import qs.services

// Superficie de cristal en capas, con las medidas del UI Kit macOS 27:
//   1. material (relleno translúcido; el desenfoque lo pone Hyprland, hypr/hyprintosh-glass.lua)
//   2. brillo interior arriba y abajo
//   3. reflejo especular del borde (GlassRim)
//   4. trazo fino exterior
// Los hijos que declares van encima del brillo y por debajo del reflejo del borde.
Rectangle {
    id: root

    property bool rim: true          // reflejo especular del borde (efecto de capa; apágalo en superficies pequeñas)
    property real gloss: 1           // 0 = sin brillo interior
    property bool specular: false    // línea fina de luz en los cantos superior e inferior (la del Dock del kit)
    property color glowColor: Theme.innerGlow
    property color specularColor: Theme.dockSpecular
    property real glowTop: 46        // alto del brillo interior superior
    property real glowBottom: 36

    color: Theme.glass
    radius: Theme.radius
    border.width: 1
    border.color: Theme.glassBorder

    Behavior on color {
        ColorAnimation { duration: Theme.animationMs }
    }

    // Brillo interior superior e inferior (inner shadows de «Glass Effect» en el kit).
    Rectangle {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: 1
        }
        height: Math.min(parent.height * 0.5, root.glowTop)
        radius: Math.max(0, root.radius - 1)
        opacity: root.gloss
        gradient: Gradient {
            GradientStop { position: 0; color: root.glowColor }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    Rectangle {
        anchors {
            bottom: parent.bottom
            left: parent.left
            right: parent.right
            margins: 1
        }
        height: Math.min(parent.height * 0.4, root.glowBottom)
        radius: Math.max(0, root.radius - 1)
        opacity: root.gloss * 0.6
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: root.glowColor }
        }
    }

    // Sin reflejo de capa (rim: false): solo una línea de luz arriba, que no cuesta nada al cambiar de tamaño.
    Rectangle {
        visible: !root.rim
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: 1
            leftMargin: root.radius
            rightMargin: root.radius
        }
        height: 1
        color: Theme.rimBright
        opacity: 0.6
    }

    // Línea especular de los cantos (Dock del kit): luz fina pegada al borde superior e inferior, que se apaga hacia las esquinas.
    Repeater {
        model: root.specular ? 2 : 0
        delegate: Rectangle {
            required property int index
            readonly property bool isTop: index === 0
            x: root.radius * 0.7
            width: root.width - root.radius * 1.4
            height: 1.5
            y: isTop ? 1 : root.height - 1 - height
            radius: height / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: root.specularColor }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    GlassRim {
        visible: root.rim
        anchors.fill: parent
        radius: root.radius
        z: 100
    }
}
