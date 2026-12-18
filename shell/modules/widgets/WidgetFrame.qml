import QtQuick
import qs.components
import qs.services
import "widgetTypes.js" as WT

// Marco arrastrable de una instancia de widget (escala, opacidad y posición vienen del store).
GlassSurface {
    id: frame

    required property var instance
    readonly property var type: WT.TYPES[instance.type]

    radius: 22
    width: type ? type.w : 240
    height: type ? type.h : 120
    x: instance.x
    y: instance.y
    scale: instance.scale
    opacity: instance.opacity
    transformOrigin: Item.TopLeft

    Loader {
        id: loader
        anchors.fill: parent
        anchors.margins: 14
        source: frame.type ? frame.type.file : ""
    }

    Binding {
        target: loader.item
        property: "instance"
        value: frame.instance
        when: loader.status === Loader.Ready && loader.item !== null
    }

    DragHandler {
        id: drag
        target: frame
        onActiveChanged: {
            if (active) return;
            WidgetStore.update(frame.instance.id, {
                x: frame.x,
                y: Math.max(Settings.options.barHeight, frame.y)
            });
        }
    }
}
