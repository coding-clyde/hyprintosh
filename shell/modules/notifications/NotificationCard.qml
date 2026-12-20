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

    width: parent ? parent.width : 340
    height: content.implicitHeight + 20
    radius: 18
    color: banner ? Theme.glass : Theme.card
    border.color: Theme.glassBorder
    border.width: 1

    // Brillo superior y rebote al pulsar.
    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
        height: Math.min(parent.height / 2, 40)
        radius: parent.radius - 1
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.innerGlow }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    Squish { target: card; pressed: cardArea.pressed; pressGrow: -0.02; pressFlatten: 0 }

    function ago() {
        const t = Notifications.arrival[notif.id];
        if (!t) return "";
        const m = Math.floor((Date.now() - t.getTime()) / 60000);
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

    Column {
        id: content
        x: 12
        y: 10
        width: card.width - 24
        spacing: 3

        Row {
            width: parent.width
            spacing: 6
            Label {
                text: card.notif.appName || "Aplicación"
                color: Theme.textSecondary
                font.pixelSize: 11
                width: parent.width - closeBtn.width - 6
                elide: Text.ElideRight
            }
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
            width: parent.width
            text: card.notif.summary
            font.bold: true
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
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
        Label {
            visible: !card.banner
            text: card.ago()
            color: Theme.textSecondary
            font.pixelSize: 11
        }
    }
}
