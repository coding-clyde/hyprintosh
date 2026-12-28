import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

// Avisos flotantes arriba a la derecha. Solo en el monitor principal de la lista.
PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: Notifications.popups.length > 0 && modelData === Quickshell.screens[0]

    WlrLayershell.namespace: "hyprintosh-banners"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Settings.options.barHeight + 6; right: 8 }
    implicitWidth: 344
    implicitHeight: Math.max(1, column.height)
    color: "transparent"

    mask: Region { item: column }

    Column {
        id: column
        width: 344
        spacing: 8

        Repeater {
            // ScriptModel conserva los banners que ya estaban: con la lista a secas, cada aviso
            // nuevo los recreaba todos y reiniciaba su caducidad.
            model: ScriptModel { values: Notifications.popups }
            NotificationCard {
                id: card
                required property var modelData
                notif: modelData
                banner: true
                width: 344

                // Entra deslizándose desde arriba a la derecha con un pequeño rebote.
                PopIn { id: popIn; target: card; from: 0.9; origin: Item.TopRight }
                Component.onCompleted: popIn.shown = true

                // Caduca a los 6 s (o según el aviso); las urgentes no caducan solas.
                Timer {
                    running: true
                    interval: card.notif.expireTimeout > 0 ? card.notif.expireTimeout * 1000 : Settings.options.notifyTimeout * 1000
                    onTriggered: if (card.notif.urgency !== 2) Notifications.removePopup(card.notif)
                }
            }
        }
    }
}
