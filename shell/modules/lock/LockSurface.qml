import Quickshell
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Effects
import qs.components
import qs.services

// Pantalla de bloqueo de un monitor: fondo desenfocado, reloj, contraseña, fecha y batería.
// Una instancia por monitor (la crea LockScreen dentro de WlSessionLockSurface).
Item {
    id: root
    property string screenName: ""
    readonly property string wallpaper: Wallpapers.pathFor(root.screenName)
    readonly property var battery: UPower.displayDevice
    property date now: new Date()

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    Rectangle { anchors.fill: parent; color: "black" }

    Image {
        id: bg
        anchors.fill: parent
        source: root.wallpaper !== "" ? "file://" + root.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            autoPaddingEnabled: false
        }
    }
    Rectangle { anchors.fill: parent; color: "#66000000" }

    // Reloj y fecha
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(root.height * 0.16)
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            color: "white"
            font.family: Theme.fontFamily
            font.weight: Font.Light
            font.pixelSize: Math.round(Math.min(root.width / 4.2, root.height / 4))
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd d 'de' MMMM")
            color: "white"
            opacity: 0.85
            font.family: Theme.fontFamily
            font.pixelSize: 22
        }
    }

    // Campo de contraseña con sacudida al fallar
    Column {
        id: auth
        width: 300
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(root.height * 0.62)
        spacing: 12
        transform: Translate { id: shift; x: 0 }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Quickshell.env("USER") || ""
            color: "white"
            opacity: 0.9
            font.family: Theme.fontFamily
            font.pixelSize: 15
        }

        GlassField {
            id: field
            width: parent.width
            password: true
            placeholder: LockScreen.lockedOut ? "Bloqueado temporalmente" : "Contraseña"
            enabled: !LockScreen.lockedOut
            onAccepted: {
                LockScreen.submit(text);
                text = "";
            }
            onEscaped: text = ""
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: LockScreen.message
            color: "#ff8a80"
            visible: text !== ""
            font.family: Theme.fontFamily
            font.pixelSize: 13
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: LockScreen.testing
            text: "Modo prueba: se desbloquea solo."
            color: "white"
            opacity: 0.7
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    SequentialAnimation {
        id: shake
        NumberAnimation { target: shift; property: "x"; to: -18; duration: 50; easing.type: Easing.OutQuad }
        NumberAnimation { target: shift; property: "x"; to: 18; duration: 80; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shift; property: "x"; to: -12; duration: 70; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shift; property: "x"; to: 12; duration: 70; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shift; property: "x"; to: 0; duration: 60; easing.type: Easing.OutQuad }
    }

    Connections {
        target: LockScreen
        function onAttemptFailed() { shake.restart(); }
    }

    // Batería (abajo a la derecha)
    Text {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        visible: root.battery !== null && root.battery.isPresent
        text: root.battery ? Math.round(root.battery.percentage * 100) + " %"
              + (root.battery.state === UPowerDeviceState.Charging ? " · cargando" : "") : ""
        color: "white"
        opacity: 0.85
        font.family: Theme.fontFamily
        font.pixelSize: 14
    }

    Component.onCompleted: Qt.callLater(() => field.focusInput())
}
