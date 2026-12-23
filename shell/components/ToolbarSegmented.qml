import QtQuick
import qs.components
import qs.services

// Control segmentado de la barra de herramientas (iconos). La selección viaja con muelle y se estira en el trayecto.
// model: lista de nombres de icono; currentIndex: seleccionado.
Item {
    id: root
    property var model: []
    property int currentIndex: 0
    readonly property int itemWidth: 34
    signal picked(int index)

    implicitWidth: model.length * itemWidth + 8
    implicitHeight: Theme.controlXL

    Elastic { item: root }

    ToolbarGroup {
        anchors.fill: parent
        elastic: false      // se estira el control entero, no solo el fondo
    }

    Rectangle {
        id: thumb
        y: 4
        height: Theme.controlXL - 8
        width: root.itemWidth
        radius: height / 2
        color: Theme.capsuleActive
        x: 4 + root.currentIndex * root.itemWidth
        property real lastX: 0
        property bool ready: false
        Behavior on x {
            enabled: !Settings.options.reduceMotion
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass }
        }
        Squish { id: thumbSquish; target: thumb; pressed: false }
        Component.onCompleted: { lastX = x; ready = true; }
        onXChanged: {
            if (ready) thumbSquish.kick(x - lastX, 0);
            lastX = x;
        }
    }

    Row {
        x: 4
        y: 4
        Repeater {
            model: root.model
            delegate: Item {
                required property int index
                required property string modelData
                width: root.itemWidth
                height: Theme.controlXL - 8
                Icon {
                    anchors.centerIn: parent
                    name: modelData
                    size: 16
                    color: Theme.toolbarSymbol
                }
                TapHandler { onTapped: root.picked(index) }
            }
        }
    }
}
