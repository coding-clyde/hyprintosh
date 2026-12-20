import QtQuick
import qs.services

// Aparición de un panel: crece desde un punto con un muelle y se funde. Úsalo como hijo del panel
// (PopIn { target: card; shown: win.visible }). La ventana se oculta de golpe, así que solo anima la entrada.
QtObject {
    id: pop
    required property Item target
    property bool shown: false
    property real from: 0.94
    property int origin: Item.Center

    readonly property bool animated: !Settings.options.reduceMotion
    property real s: shown || !animated ? 1 : from
    Behavior on s {
        enabled: pop.animated
        SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.0005 }
    }
    property real o: shown || !animated ? 1 : 0
    Behavior on o {
        enabled: pop.animated
        NumberAnimation { duration: Theme.animationMs; easing.type: Easing.OutCubic }
    }

    readonly property Binding scaleBinding: Binding { target: pop.target; property: "scale"; value: pop.s }
    readonly property Binding opacityBinding: Binding { target: pop.target; property: "opacity"; value: pop.o }
    readonly property Binding originBinding: Binding { target: pop.target; property: "transformOrigin"; value: pop.origin }
}
