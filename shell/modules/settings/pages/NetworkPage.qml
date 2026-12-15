import QtQuick
import qs.components
import qs.services

Column {
    id: page
    spacing: 16

    Component.onCompleted: {
        Network.refresh();
        Network.scan();
    }

    Label {
        visible: System.tools.nmcli === false
        text: "Falta NetworkManager: " + System.hints.nmcli
        color: Theme.textSecondary
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Wi-Fi"
            GlassSwitch {
                checked: Network.radio
                onToggled: Network.setRadio(!Network.radio)
            }
        }

        SettingsRow {
            title: "Conexión actual"
            subtitle: Network.connection !== "" ? Network.connection + (Network.wifi ? " (Wi-Fi)" : " (cable)") : "Sin conexión"
            GlassButton {
                text: "Buscar redes"
                onClicked: Network.scan()
            }
        }
    }

    SettingsGroup {
        width: parent.width
        visible: Network.radio && Network.networks.length > 0

        Repeater {
            model: Network.networks
            delegate: SettingsRow {
                id: row
                required property var modelData
                title: modelData.ssid
                subtitle: modelData.active ? "Conectada" : ("Señal " + modelData.signal + "%" + (modelData.secure ? " · protegida" : ""))

                GlassField {
                    id: pass
                    visible: row.modelData.secure && !row.modelData.active
                    implicitWidth: 150
                    password: true
                    placeholder: "Contraseña"
                }
                GlassButton {
                    visible: !row.modelData.active
                    text: "Conectar"
                    onClicked: Network.connectWifi(row.modelData.ssid, pass.text)
                }
            }
        }
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Theme.textSecondary
        text: "Si la red ya está guardada, deja la contraseña vacía."
    }
}
