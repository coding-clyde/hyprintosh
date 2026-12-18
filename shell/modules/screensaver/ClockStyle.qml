import QtQuick
import qs.services

// Reloj grande, con una deriva lenta para no quemar la pantalla.
Item {
    id: root
    property date now: new Date()
    property real drift: 0

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    SequentialAnimation on drift {
        running: true
        loops: Animation.Infinite
        NumberAnimation { to: 30; duration: 120000; easing.type: Easing.InOutSine }
        NumberAnimation { to: -30; duration: 120000; easing.type: Easing.InOutSine }
    }

    Column {
        id: col
        x: (root.width - width) / 2 + root.drift
        y: (root.height - height) / 2
        spacing: Math.round(root.height / 60)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            color: "#f5f5f7"
            font.family: Theme.fontFamily
            font.weight: Font.Light
            font.pixelSize: Math.round(Math.min(root.width / 4.2, root.height / 2.4))
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd d 'de' MMMM")
            color: "#a1a1a6"
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(Math.min(root.width / 26, root.height / 26))
        }
    }
}
