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
        height: Math.min(parent.height * 0.5, 46)
        radius: Math.max(0, root.radius - 1)
        opacity: root.gloss
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.innerGlow }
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
        height: Math.min(parent.height * 0.4, 36)
        radius: Math.max(0, root.radius - 1)
        opacity: root.gloss * 0.6
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Theme.innerGlow }
        }
    }

    GlassRim {
        visible: root.rim
        anchors.fill: parent
        radius: root.radius
        z: 100
    }
}
