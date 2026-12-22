import QtQuick
import QtQuick.Effects
import qs.services

// Tarjeta que agrupa filas (SettingsRow) separadas por una línea fina.
// Capas: sombra suave (profundidad), tarjeta recortada con las filas y trazo fino.
Item {
    id: root
    default property alias rows: col.data

    implicitHeight: col.implicitHeight

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        offset: Qt.vector2d(0, 2)
        blur: 10
        spread: 0
        color: Theme.cardShadow
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusGroup
        color: Theme.cardSeparator
        clip: true

        Column {
            id: col
            width: parent.width
            spacing: 1
        }
    }

    // Trazo fino por encima de las filas.
    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusGroup
        color: "transparent"
        border.width: 1
        border.color: Theme.cardSeparator
        enabled: false
    }
}
