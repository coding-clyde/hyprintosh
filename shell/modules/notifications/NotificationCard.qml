import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import qs.components
import qs.services

// Tarjeta de una notificación. `banner` = true la muestra como aviso flotante.
Rectangle {
    id: card

    required property var notif
    property bool banner: false

    width: parent ? parent.width : 344
    height: Math.max(content.implicitHeight + 20, 56)
    radius: 20
    color: banner ? Theme.glass : Theme.card
    border.color: Theme.glassBorder
    border.width: banner ? Theme.glassBorderWidth : 1

    // Canto de cristal y rebote al pulsar.
    GlassRim { anchors.fill: parent; radius: card.radius }
    Squish { target: card; pressed: cardArea.pressed; pressGrow: -0.02; pressFlatten: 0 }

    // Se recalcula cada medio minuto: si no, se quedaba en «ahora».
    property real now: Date.now()
    Timer { interval: 30000; running: card.visible; repeat: true; onTriggered: card.now = Date.now() }

    function ago() {
        const t = Notifications.arrival[notif.id];
        if (!t) return "";
        const m = Math.floor(Math.max(0, now - t.getTime()) / 60000);
        return m < 1 ? "ahora" : (m < 60 ? "hace " + m + " min" : "hace " + Math.floor(m / 60) + " h");
    }

    MouseArea {
        id: cardArea
        anchors.fill: parent
        onClicked: {
            const d = card.notif.actions.find(a => a.identifier === "default");
            if (d) d.invoke();
            Notifications.dismiss(card.notif);
        }
    }

    AppIcon {
        id: appIcon
        x: 12
        y: 12
        size: 32
        name: card.notif.appIcon || card.notif.desktopEntry || card.notif.appName
        label: card.notif.appName
    }

    Column {
        id: content
        x: 54
        y: 10
        width: card.width - x - 12
        spacing: 3

        Row {
            width: parent.width
            spacing: 6
            Label {
                width: parent.width - when.width - closeBtn.width - 12
                text: card.notif.summary || card.notif.appName
                textFormat: Text.PlainText
                font.bold: true
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Label { id: when; text: card.ago(); color: Theme.textSecondary; font.pixelSize: 11 }
            Label {
                id: closeBtn
                text: "✕"
                color: Theme.textSecondary
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    onClicked: Notifications.dismiss(card.notif)
                }
            }
        }
        Label {
            visible: text !== ""
            width: parent.width
            text: card.notif.body
            textFormat: Text.StyledText
            color: Theme.textSecondary
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
        }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: card.notif.actions.filter(a => a.identifier !== "default")
                GlassButton {
                    required property var modelData
                    text: modelData.text
                    onClicked: { modelData.invoke(); Notifications.dismiss(card.notif); }
                }
            }
        }
    }
}
