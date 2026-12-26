import Quickshell
import QtQuick
import qs.components
import qs.services

// Menú de sesión. Las acciones destructivas pasan por la alerta de confirmación.
PanelCard {
    id: card
    name: "session"
    place: "center"
    cardWidth: 280
    exclusive: true

    readonly property var actions: [
        { text: "Bloquear pantalla", run: () => Quickshell.execDetached(["hyprlock"]), need: "hyprlock" },
        { text: "Reposo", run: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { text: "Cerrar sesión…", run: () => Alerts.logout() },
        { text: "Reiniciar…", run: () => Alerts.restart() },
        { text: "Apagar equipo…", run: () => Alerts.shutdown() }
    ]

    Label { text: "Sesión"; font.bold: true; font.pixelSize: 16 }

    Repeater {
        model: card.actions
        GlassButton {
            required property var modelData
            width: card.cardWidth - 28
            enabled: !modelData.need || System.tools[modelData.need] === true
            text: enabled ? modelData.text : modelData.text + " (falta " + modelData.need + ")"
            onClicked: {
                Panels.close();
                modelData.run();
            }
        }
    }
}
