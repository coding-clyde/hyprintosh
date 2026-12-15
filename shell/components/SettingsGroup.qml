import QtQuick
import qs.services

// Tarjeta que agrupa filas (SettingsRow) separadas por una línea fina.
Rectangle {
    default property alias rows: col.data

    implicitHeight: col.implicitHeight
    radius: 10
    color: Theme.glassBorder
    clip: true

    Column {
        id: col
        width: parent.width
        spacing: 1
    }
}
