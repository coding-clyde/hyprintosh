import QtQuick
import qs.components
import qs.services

// Cápsula de la barra de herramientas (kit macOS 27): alto 36 (XL) o 24 (Medium), radio de cápsula,
// relleno y borde del kit y un brillo fino arriba. Los hijos se colocan en fila dentro de `content`.
Rectangle {
    id: root
    property int controlSize: Theme.controlXL
    property bool elastic: true     // se estira al arrastrarlo
    default property alias content: row.data

    implicitWidth: row.implicitWidth + 8
    implicitHeight: controlSize
    radius: Theme.radiusCapsule
    color: Theme.capsuleFill
    border.width: 1
    border.color: Theme.capsuleEdge

    GlassRim { anchors.fill: parent; radius: height / 2 }

    Elastic { item: root; enabled: root.elastic && !Settings.options.reduceMotion }
    // Al pulsar, el cristal crece un poco.
    PointHandler { id: press; enabled: root.elastic }
    Squish { target: root; pressed: press.active; pressGrow: 0.05; pressFlatten: 0 }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 0
    }
}
