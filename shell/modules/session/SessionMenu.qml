import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.components
import qs.services

// Menú de sesión. Las acciones destructivas piden un segundo clic.
PanelCard {
    id: card
    name: "session"
    place: "center"
    cardWidth: 280
    exclusive: true

    property string armed: ""

    readonly property var actions: [
        { id: "lock", text: "Bloquear pantalla", custom: "lock" },
        { id: "suspend", text: "Suspender", cmd: ["systemctl", "suspend"] },
        { id: "logout", text: "Cerrar sesión…", dispatch: "exit", confirm: true },
        { id: "reboot", text: "Reiniciar…", cmd: ["systemctl", "reboot"], confirm: true },
        { id: "poweroff", text: "Apagar…", cmd: ["systemctl", "poweroff"], confirm: true }
    ]

    onVisibleChanged: armed = ""

    Label { text: "Sesión"; font.bold: true; font.pixelSize: 16 }

    Repeater {
        model: card.actions
        GlassButton {
            required property var modelData
            width: card.cardWidth - 28
            enabled: !modelData.need || System.tools[modelData.need] === true
            text: card.armed === modelData.id ? "Pulsa otra vez para confirmar" : (enabled ? modelData.text : modelData.text + " (falta " + modelData.need + ")")
            onClicked: {
                if (modelData.confirm && card.armed !== modelData.id) {
                    card.armed = modelData.id;
                    return;
                }
                Panels.close();
                if (modelData.custom === "lock") LockScreen.lock();
                else if (modelData.dispatch) Hypr.dispatch(modelData.dispatch);
                else Quickshell.execDetached(modelData.cmd);
            }
        }
    }
}
