import QtQuick
import qs.components
import qs.services

// Continuidad: Compartir, portapapeles universal y sincronización con dispositivos KDE Connect.
Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Compartir"
            subtitle: "Envía archivos, enlaces y texto a tus dispositivos; continúa lo que tienes abierto."
            GlassButton { text: "Abrir"; onClicked: Share.toggle() }
        }
        SettingsRow {
            title: "Avisar de archivos nuevos en Descargas"
            subtitle: "Notifica cuando aparece un archivo nuevo (llegue por KDE Connect o por el navegador)."
            GlassSwitch { checked: Share.options.receive; onToggled: Share.setReceive(!Share.options.receive) }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Sincronizar el portapapeles"
            subtitle: Clipboard.syncStatus !== "" ? Clipboard.syncStatus
                : "Lo que copias se envía a los dispositivos elegidos. Lo que parece contraseña, clave o tarjeta no se envía."
            GlassSwitch { checked: Clipboard.extras.sync; onToggled: Clipboard.setSync(!Clipboard.extras.sync) }
        }
        SettingsRow {
            title: "Pausar la sincronización"
            subtitle: Clipboard.extras.paused ? "En pausa: no se envía nada." : "Activa."
            GlassSwitch { checked: Clipboard.extras.paused; onToggled: Clipboard.setPaused(!Clipboard.extras.paused) }
        }
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: KdeConnect.devices.filter(d => d.paired)
            delegate: SettingsRow {
                required property var modelData
                width: parent.width
                title: modelData.name
                subtitle: modelData.reachable ? "Conectado" : "Sin conexión"
                GlassSwitch {
                    checked: Clipboard.syncDeviceOn(modelData.id)
                    onToggled: Clipboard.setSyncDevice(modelData.id, !Clipboard.syncDeviceOn(modelData.id))
                }
            }
        }
        SettingsRow {
            title: "Herramientas"
            subtitle: "Hacen falta kdeconnect, wl-clipboard y libnotify (avisos)."
            Label {
                text: ["notify-send", "wl-paste", "wl-copy"].filter(t => System.tools[t] !== true).length === 0
                    ? "Completas" : "Faltan: " + ["notify-send", "wl-paste", "wl-copy"].filter(t => System.tools[t] !== true).join(", ")
                color: Theme.textSecondary
            }
        }
    }
}
