import Quickshell.Bluetooth
import QtQuick
import qs.components
import qs.services

Column {
    id: page
    spacing: 16

    readonly property var adapter: Bluetooth.defaultAdapter

    Label {
        visible: page.adapter === null
        text: "No hay adaptador Bluetooth (en una máquina virtual es lo habitual)."
        color: Theme.textSecondary
    }

    SettingsGroup {
        width: parent.width
        visible: page.adapter !== null

        SettingsRow {
            title: "Bluetooth"
            GlassSwitch {
                checked: page.adapter !== null && page.adapter.enabled
                onToggled: page.adapter.enabled = !page.adapter.enabled
            }
        }

        SettingsRow {
            title: "Buscar dispositivos"
            visible: page.adapter !== null && page.adapter.enabled
            GlassSwitch {
                checked: page.adapter !== null && page.adapter.discovering
                onToggled: page.adapter.discovering = !page.adapter.discovering
            }
        }
    }

    SettingsGroup {
        width: parent.width
        visible: page.adapter !== null && page.adapter.enabled && Bluetooth.devices.values.length > 0

        Repeater {
            model: Bluetooth.devices.values
            delegate: SettingsRow {
                required property var modelData
                title: modelData.name || modelData.address
                subtitle: (modelData.connected ? "Conectado" : (modelData.paired ? "Emparejado" : "Disponible"))
                GlassButton {
                    text: modelData.connected ? "Desconectar" : "Conectar"
                    onClicked: modelData.connected = !modelData.connected
                }
            }
        }
    }
}
