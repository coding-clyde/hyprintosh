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

    // Notificaciones agrupadas por aplicación; con más de 2, se pliegan hasta pulsar la cabecera.
    property var expanded: ({})
    readonly property var groups: {
        const m = {}, out = [];
        for (const n of Notifications.history) {
            const k = n.appName || "Aplicación";
            if (!m[k]) { m[k] = { app: k, items: [] }; out.push(m[k]); }
            m[k].items.push(n);
        }
        return out;
    }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 440)
        visible: Notifications.count > 0
        clip: true
        spacing: 12
        model: groups
        delegate: Column {
            id: grp
            required property var modelData
            width: ListView.view.width
            spacing: 6
            readonly property bool open: modelData.items.length <= 2 || expanded[modelData.app] === true

            Row {
                width: parent.width
                Label {
                    text: grp.modelData.app + (grp.modelData.items.length > 1 ? "  ·  " + grp.modelData.items.length : "")
                    font.bold: true
                    width: parent.width - clearGroup.width - 6
                    elide: Text.ElideRight
                    TapHandler {
                        enabled: grp.modelData.items.length > 2
                        onTapped: { const e = Object.assign({}, expanded); e[grp.modelData.app] = !grp.open; expanded = e; }
                    }
                }
                Label {
                    id: clearGroup
                    text: "Borrar"
                    color: Theme.accent
                    font.pixelSize: 12
                    TapHandler { onTapped: grp.modelData.items.slice().forEach(n => Notifications.dismiss(n)) }
                }
            }
            Repeater {
                model: grp.open ? grp.modelData.items : grp.modelData.items.slice(0, 1)
                delegate: NotificationCard {
                    required property var modelData
                    notif: modelData
                    width: grp.width
                }
            }
            Label {
                visible: !grp.open
                text: "Mostrar " + (grp.modelData.items.length - 1) + " más"
                color: Theme.textSecondary
                font.pixelSize: 11
                TapHandler { onTapped: { const e = Object.assign({}, expanded); e[grp.modelData.app] = true; expanded = e; } }
            }
        }
    }
}
