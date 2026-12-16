import QtQuick
import qs.components
import qs.services

// Tarjeta de cristal arrastrable; la posición se guarda en los ajustes.
GlassSurface {
    id: root

    required property string widgetId
    property real defaultX: 40
    property real defaultY: 80
    default property alias contents: body.data

    radius: 22
    width: 240
    height: body.implicitHeight + 28
    visible: Settings.options.widgetsOn[widgetId] === true

    x: Settings.options.widgetPositions[widgetId]?.x ?? defaultX
    y: Settings.options.widgetPositions[widgetId]?.y ?? defaultY

    Column {
        id: body
        x: 14
        y: 14
        width: root.width - 28
        spacing: 6
    }

    DragHandler {
        id: drag
        target: root
        onActiveChanged: {
            if (active) return;
            const p = Object.assign({}, Settings.options.widgetPositions);
            p[root.widgetId] = { x: Math.max(0, Math.round(root.x)), y: Math.max(Settings.options.barHeight, Math.round(root.y)) };
            Settings.options.widgetPositions = p;
        }
    }
}
