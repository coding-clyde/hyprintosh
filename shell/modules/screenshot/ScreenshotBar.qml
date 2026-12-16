import QtQuick
import qs.components
import qs.services

PanelCard {
    id: card
    name: "screenshot"
    place: "bottom"
    cardWidth: 420

    readonly property bool ready: ["grim", "slurp", "notify-send", "wl-copy"].every(t => System.tools[t] === true)

    Label { text: "Captura de pantalla"; font.bold: true }

    Row {
        spacing: 8
        GlassButton { text: "Pantalla completa"; enabled: card.ready; onClicked: Screenshot.capture("screen") }
        GlassButton { text: "Ventana"; enabled: card.ready; onClicked: Screenshot.capture("window") }
        GlassButton { text: "Selección"; enabled: card.ready; onClicked: Screenshot.capture("region") }
    }

    Label {
        visible: !card.ready
        width: parent.width
        wrapMode: Text.Wrap
        color: Theme.textSecondary
        text: "Faltan: " + ["grim", "slurp", "notify-send", "wl-copy"].filter(t => System.tools[t] !== true).join(", ")
    }
}
