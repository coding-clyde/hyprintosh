import QtQuick
import qs.components
import qs.services

PanelCard {
    id: card
    name: "clipboard"
    place: "center"
    cardWidth: 440
    exclusive: true

    onVisibleChanged: if (visible) { Clipboard.refresh(); search.text = ""; search.focusInput(); }

    readonly property var shown: Clipboard.items.filter(i => i.preview.toLowerCase().includes(search.text.toLowerCase()))

    Label { text: "Portapapeles"; font.bold: true; font.pixelSize: 16 }

    Label {
        visible: !Clipboard.available
        width: parent.width
        wrapMode: Text.Wrap
        color: Theme.textSecondary
        text: "Faltan herramientas: " + ["wl-paste", "wl-copy", "cliphist"].filter(t => System.tools[t] !== true).join(", ")
            + ". Instálalas con pacman (wl-clipboard y cliphist)."
    }

    Row {
        visible: Clipboard.available
        width: parent.width
        Label { text: "Guardar historial"; width: parent.width - hist.width; anchors.verticalCenter: parent.verticalCenter }
        GlassSwitch {
            id: hist
            checked: Settings.options.clipboardHistory
            onToggled: Settings.options.clipboardHistory = !Settings.options.clipboardHistory
        }
    }

    GlassField {
        id: search
        visible: Clipboard.available
        width: parent.width
        placeholder: "Buscar"
        onEscaped: Panels.close()
        onAccepted: if (card.shown.length > 0) { Clipboard.copy(card.shown[0]); Panels.close(); }
    }

    ListView {
        visible: Clipboard.available
        width: parent.width
        height: Math.min(contentHeight, 360)
        clip: true
        spacing: 4
        model: card.shown
        delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: 32
            radius: 10
            color: hit.containsMouse ? Theme.highlight : "transparent"
            Behavior on color { ColorAnimation { duration: 90 } }
            Label {
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                text: parent.modelData.preview
                textFormat: Text.PlainText      // el HTML copiado se ve como texto, no se interpreta
                elide: Text.ElideRight
            }
            MouseArea {
                id: hit
                anchors.fill: parent
                hoverEnabled: true
                onClicked: { Clipboard.copy(parent.modelData); Panels.close(); }
            }
        }
    }

    GlassButton {
        visible: Clipboard.available
        text: "Borrar historial"
        enabled: Clipboard.items.length > 0
        onClicked: Clipboard.wipe()
    }
}
