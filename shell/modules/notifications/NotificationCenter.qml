import QtQuick
import qs.components
import qs.services

PanelCard {
    name: "notifications"
    cardWidth: 380

    Row {
        width: parent.width
        Label { text: "Notificaciones"; font.bold: true; font.pixelSize: 16; width: parent.width - clear.width }
        GlassButton {
            id: clear
            text: "Borrar todo"
            enabled: Notifications.count > 0
            onClicked: Notifications.clearAll()
        }
    }

    Row {
        width: parent.width
        Label { text: "No molestar"; width: parent.width - dnd.width; anchors.verticalCenter: parent.verticalCenter }
        GlassSwitch {
            id: dnd
            checked: Settings.options.dnd
            onToggled: Settings.options.dnd = !Settings.options.dnd
        }
    }

    Label {
        visible: Notifications.count === 0
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        topPadding: 20
        bottomPadding: 20
        text: "Sin notificaciones"
        color: Theme.textSecondary
    }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 420)
        visible: Notifications.count > 0
        clip: true
        spacing: 8
        model: Notifications.history
        delegate: NotificationCard {
            required property var modelData
            notif: modelData
            width: ListView.view.width
        }
    }
}
