import QtQuick
import qs.services

// Física de gel para el cristal: al pulsar se aplasta y rebota con un muelle (squash & stretch),
// al arrastrar se estira en la dirección del movimiento y vuelve con rebote.
// Uso: Squish { target: root; pressed: tap.pressed }   y, al arrastrar, squish.kick(dx, dy).
// Con «Reducir movimiento» (Accesibilidad) no anima nada.
QtObject {
    id: sq

    required property Item target
    property bool pressed: false
    // Crecimiento uniforme al pulsar y aplastamiento vertical extra (fracciones: 0.06 = 6 %).
    property real pressGrow: 0.05
    property real pressFlatten: 0.04
    // Cuánto se estira por píxel de movimiento y tope del estiramiento.
    property real stretchGain: 0.012
    property real stretchMax: 0.22
    // Punto fijo de la deformación (por defecto el centro del elemento).
    property real originX: target ? target.width / 2 : 0
    property real originY: target ? target.height / 2 : 0

    readonly property bool animated: !Settings.options.reduceMotion

    property real kickX: 0
    property real kickY: 0
    function kick(dx, dy) {
        if (!animated)
            return;
        kickX = dx;
        kickY = dy;
        settle.restart();
    }

    readonly property real stretchX: Math.min(stretchMax, Math.abs(kickX) * stretchGain)
    readonly property real stretchY: Math.min(stretchMax, Math.abs(kickY) * stretchGain)
    // Conserva el volumen: lo que se estira en un eje se encoge la mitad en el otro.
    readonly property real wantX: !animated ? 1 : 1 + (pressed ? pressGrow + pressFlatten * 0.6 : 0) + stretchX - stretchY * 0.5
    readonly property real wantY: !animated ? 1 : 1 + (pressed ? pressGrow - pressFlatten : 0) + stretchY - stretchX * 0.5

    property real sx: wantX
    property real sy: wantY
    Behavior on sx {
        enabled: sq.animated
        SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.0005 }
    }
    Behavior on sy {
        enabled: sq.animated
        SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.0005 }
    }

    readonly property Timer settleTimer: Timer {
        id: settle
        interval: 70
        onTriggered: {
            sq.kickX = 0;
            sq.kickY = 0;
        }
    }

    readonly property Scale xform: Scale {
        origin.x: sq.originX
        origin.y: sq.originY
        xScale: sq.sx
        yScale: sq.sy
    }

    Component.onCompleted: {
        if (!target)
            return;
        // Conserva las transformaciones que el elemento ya tuviera (p. ej. un Translate de arrastre).
        const list = [];
        for (let i = 0; i < target.transform.length; i++)
            list.push(target.transform[i]);
        list.push(xform);
        target.transform = list;
    }
}
