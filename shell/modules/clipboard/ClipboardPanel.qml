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

    readonly property var shown: Clipboard.search(search.text)
    readonly property var pairedDevices: KdeConnect.devices.filter(d => d.paired)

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
        placeholder: "Buscar (tipo:imagen, tipo:enlace, fecha:hoy, fijados, -excluir)"
        onEscaped: Panels.close()
        onAccepted: if (card.shown.length > 0) { Clipboard.copy(card.shown[0]); Panels.close(); }
    }

    ListView {
        visible: Clipboard.available
        width: parent.width
        height: Math.min(contentHeight, 240)
        clip: true
        spacing: 4
        model: card.shown
        delegate: Rectangle {
            id: row
            required property var modelData
            width: ListView.view.width
            height: 32
            radius: 8
            color: hit.containsMouse ? Theme.highlight : "transparent"

            Label {
                anchors { left: parent.left; right: pin.left; verticalCenter: parent.verticalCenter; margins: 10 }
                text: (row.modelData.pinned ? "• " : "") + row.modelData.preview
                elide: Text.ElideRight
            }
            MouseArea {
                id: hit
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: pin.left }
                hoverEnabled: true
                onClicked: { Clipboard.copy(row.modelData); Panels.close(); }
            }
            GlassButton {
                id: pin
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                text: row.modelData.pinned ? "Quitar" : "Fijar"
                onClicked: Clipboard.togglePin(row.modelData.preview)
            }
        }
    }

    Label {
        visible: Clipboard.available && Clipboard.items.length > 0 && card.shown.length === 0
        width: parent.width
        color: Theme.textSecondary
        text: "Nada coincide con la búsqueda."
    }

    // Snippets: textos que se guardan para siempre (no caducan con el historial).
    Label { visible: Clipboard.available; text: "Snippets"; font.bold: true; color: Theme.textSecondary }

    Row {
        visible: Clipboard.available
        width: parent.width
        spacing: 6
        GlassField { id: snipName; width: 120; placeholder: "Nombre" }
        GlassField { id: snipText; width: parent.width - 120 - addSnip.width - 12; placeholder: "Texto" }
        GlassButton {
            id: addSnip
            text: "Añadir"
            onClicked: { if (Clipboard.addSnippet(snipName.text, snipText.text)) { snipName.text = ""; snipText.text = ""; } }
        }
    }

    Repeater {
        model: Clipboard.available ? Clipboard.extras.snippets : []
        delegate: Row {
            required property var modelData
            width: card.width
            spacing: 6
            Label { width: card.width - 170; elide: Text.ElideRight; text: modelData.name + ": " + modelData.text.replace(/\n/g, " ") }
            GlassButton { text: "Copiar"; onClicked: { Clipboard.copyText(modelData.text); Panels.close(); } }
            GlassButton { text: "Quitar"; onClicked: Clipboard.removeSnippet(modelData.id) }
        }
    }

    // Sincronización con mis dispositivos (clipsync.sh): solo lo que copias, nunca contenido sensible.
    Label { visible: Clipboard.available; text: "Sincronizar"; font.bold: true; color: Theme.textSecondary }

    Row {
        visible: Clipboard.available
        width: parent.width
        Label { text: "Sincronizar con dispositivos"; width: parent.width - sync.width - pauseBtn.width - 12; anchors.verticalCenter: parent.verticalCenter }
        GlassButton { id: pauseBtn; text: Clipboard.extras.paused ? "Reanudar" : "Pausar"; onClicked: Clipboard.setPaused(!Clipboard.extras.paused) }
        GlassSwitch { id: sync; checked: Clipboard.extras.sync; onToggled: Clipboard.setSync(!Clipboard.extras.sync) }
    }

    Repeater {
        model: Clipboard.available ? card.pairedDevices : []
        delegate: Row {
            required property var modelData
            width: card.width
            Label {
                width: parent.width - dsw.width
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.name + (modelData.reachable ? "" : " (sin conexión)")
                color: modelData.reachable ? Theme.text : Theme.textSecondary
            }
            GlassSwitch {
                id: dsw
                checked: Clipboard.syncDeviceOn(modelData.id)
                onToggled: Clipboard.setSyncDevice(modelData.id, !Clipboard.syncDeviceOn(modelData.id))
            }
        }
    }

    Label {
        visible: Clipboard.available && Clipboard.syncStatus !== ""
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Theme.textSecondary
        text: Clipboard.syncStatus
    }

    GlassButton {
        visible: Clipboard.available
        text: "Borrar historial"
        enabled: Clipboard.items.length > 0
        onClicked: Clipboard.wipe()
    }
}
