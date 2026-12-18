import QtQuick
import qs.components
import qs.services

// Panel del asistente (SUPER+ALT+A o "panel toggle assistant"). Orden escrita, respuesta, confirmación e historial.
PanelCard {
    id: card
    name: "assistant"
    place: "center"
    cardWidth: 520
    exclusive: true

    onVisibleChanged: if (visible) { input.text = ""; input.focusInput(); }

    Label { text: "Asistente"; font.bold: true; font.pixelSize: 16 }

    GlassField {
        id: input
        width: parent.width
        placeholder: "Escribe una orden, p. ej. «pon el volumen al 40»"
        onAccepted: { if (input.text.trim() !== "") Assistant.ask(input.text); input.text = ""; }
        onEscaped: Panels.close()
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        visible: Assistant.reply !== ""
        text: Assistant.reply
    }

    Row {
        visible: Assistant.pending !== null
        spacing: 8
        GlassButton { text: "Confirmar"; onClicked: Assistant.confirm() }
        GlassButton { text: "Cancelar"; onClicked: Assistant.cancel() }
    }

    GlassButton {
        visible: Assistant.lastWeb !== null
        text: "Abrir en el navegador"
        onClicked: Assistant.openLastWeb()
    }

    Label {
        width: parent.width
        visible: Actions.running
        color: Theme.textSecondary
        wrapMode: Text.Wrap
        text: Actions.status
    }

    Label { text: "Historial"; color: Theme.textSecondary; visible: Assistant.history.length > 0 }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 220)
        clip: true
        spacing: 4
        model: Assistant.history.slice(0, 8)
        visible: Assistant.history.length > 0
        delegate: Column {
            required property var modelData
            width: ListView.view.width
            Label { width: parent.width; elide: Text.ElideRight; text: (modelData.ok ? "✓ " : "✗ ") + modelData.text }
            Label { width: parent.width; elide: Text.ElideRight; color: Theme.textSecondary; text: modelData.detail }
        }
    }

    GlassButton {
        text: "Permisos del asistente"
        onClicked: { Panels.close(); SettingsApp.show("AssistantPage.qml"); }
    }
}
