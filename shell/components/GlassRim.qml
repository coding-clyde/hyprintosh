import QtQuick
import QtQuick.Effects
import qs.services

// Reflejo especular del borde del Liquid Glass: un anillo fino cuya luz cae en diagonal,
// intensa en la esquina superior izquierda y con un reflejo más débil en la inferior derecha.
// Es un efecto de capa: úsalo en superficies grandes (ventana, paneles), no en cada botón.
Item {
    id: root
    property real radius: Theme.radiusWindow
    property real thickness: 1.25
    property real strength: 1

    enabled: false
    opacity: strength

    layer.enabled: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: ring
    }

    // La luz: un degradado rotado 45° (los Gradient de QtQuick solo son horizontales o verticales).
    Rectangle {
        width: root.width + root.height
        height: width
        anchors.centerIn: parent
        rotation: 45
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.00; color: Theme.rimFar }
            GradientStop { position: 0.20; color: Theme.rimDim }
            GradientStop { position: 0.50; color: Theme.rimDim }
            GradientStop { position: 0.80; color: Theme.rimDim }
            GradientStop { position: 1.00; color: Theme.rimBright }
        }
    }

    // La máscara: solo el anillo (un rectángulo redondeado con borde y sin relleno) deja pasar la luz,
    // así las esquinas de fuera del radio también quedan transparentes.
    Item {
        id: ring
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: "transparent"
            border.width: root.thickness
            border.color: "black"
        }
    }
}
