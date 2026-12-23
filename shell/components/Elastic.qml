import QtQuick
import qs.services

// Estiramiento de gel del Liquid Glass: al pulsar y arrastrar un control, se alarga hacia el puntero
// con resistencia y al soltar vuelve con rebote. Ponlo como hijo del elemento que se estira (`item`).
DragHandler {
    id: root
    required property Item item
    property real reach: 16       // cuánto puede desplazarse como máximo, en px

    target: null
    enabled: !Settings.options.reduceMotion

    function rubber(d) { return root.reach * Math.tanh(d / (root.reach * 4)) }

    property real pullX: active ? rubber(activeTranslation.x) : 0
    property real pullY: active ? rubber(activeTranslation.y) : 0
    Behavior on pullX { SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.01 } }
    Behavior on pullY { SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.01 } }

    // Se alarga en la dirección del tirón y adelgaza en la otra.
    readonly property Scale stretch: Scale {
        origin.x: root.item.width / 2
        origin.y: root.item.height / 2
        xScale: 1 + Math.abs(root.pullX) / Math.max(root.item.width, 1) - Math.abs(root.pullY) / 160
        yScale: 1 + Math.abs(root.pullY) / Math.max(root.item.height, 1) * 0.6 - Math.abs(root.pullX) / 220
    }
    readonly property Translate shift: Translate { x: root.pullX * 0.6; y: root.pullY * 0.6 }

    Component.onCompleted: {
        const list = [];
        for (let i = 0; i < item.transform.length; i++)
            list.push(item.transform[i]);
        item.transform = list.concat([stretch, shift]);
    }
}
