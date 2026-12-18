import Quickshell
import QtQuick
import qs.components
import qs.services

// KDE Connect: dispositivos reales (kdeconnect-cli y D-Bus). Las notificaciones y los reproductores del móvil
// llegan por sí solos a Notificaciones y Multimedia; los archivos se envían desde el menú contextual de Finder.
Column {
    id: page
    spacing: 16
    Component.onCompleted: KdeConnect.refresh()

    Label {
        visible: !KdeConnect.available
        width: parent.width
        wrapMode: Text.Wrap
        color: Theme.textSecondary
        text: KdeConnect.error !== "" ? KdeConnect.error : "Buscando dispositivos…"
    }

    Repeater {
        model: KdeConnect.devices
        delegate: SettingsGroup {
            id: dev
            required property var modelData
            width: page.width

            SettingsRow {
                title: dev.modelData.name
                subtitle: (dev.modelData.paired ? (dev.modelData.reachable ? "Emparejado y conectado" : "Emparejado, sin conexión") : "Sin emparejar")
                    + (dev.modelData.battery >= 0 ? " · batería " + dev.modelData.battery + " %" + (dev.modelData.charging ? " (cargando)" : "") : "")
                GlassButton {
                    text: dev.modelData.paired ? "Desemparejar" : "Emparejar"
                    onClicked: dev.modelData.paired ? KdeConnect.unpair(dev.modelData.id) : KdeConnect.pair(dev.modelData.id)
                }
            }

            SettingsRow {
                visible: dev.modelData.paired && dev.modelData.reachable
                title: "Acciones"
                subtitle: "Enviar el portapapeles, hacer sonar el móvil o comprobar la conexión"
                Row {
                    spacing: 6
                    GlassButton { text: "Portapapeles"; onClicked: KdeConnect.sendClipboard(dev.modelData.id) }
                    GlassButton { text: "Sonar"; onClicked: KdeConnect.ring(dev.modelData.id) }
                    GlassButton { text: "Ping"; onClicked: KdeConnect.ping(dev.modelData.id) }
                }
            }

            SettingsRow {
                visible: dev.modelData.paired && dev.modelData.reachable
                title: "Enviar texto"
                GlassField {
                    id: txt
                    width: 220
                    placeholder: "Texto"
                    onAccepted: { if (text !== "") { KdeConnect.sendText(dev.modelData.id, text); text = ""; } }
                }
            }
        }
    }

    SettingsGroup {
        width: parent.width
        SettingsRow {
            title: "Archivos recibidos"
            subtitle: "KDE Connect los guarda en Descargas por defecto"
            GlassButton { text: "Abrir en Finder"; onClicked: AppWindows.openFinder(Files.userDirs.downloads || Files.home + "/Downloads") }
        }
        SettingsRow {
            title: "Compartir archivos"
            subtitle: "Ventana Compartir: elegir archivos o continuar lo que tienes abierto."
            GlassButton { text: "Abrir"; onClicked: Share.toggle() }
        }
        SettingsRow {
            title: "Buscar dispositivos"
            GlassButton { text: "Actualizar"; onClicked: KdeConnect.refresh() }
        }
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Theme.textSecondary
        text: "Para enviar archivos: clic derecho sobre uno en Finder → «Enviar a…». Las notificaciones del móvil aparecen en el Centro de notificaciones y los controles multimedia del móvil en el Centro de control."
    }
}
