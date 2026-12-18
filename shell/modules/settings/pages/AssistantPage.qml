import QtQuick
import qs.components
import qs.services
import "../../../services/assistant.js" as S

// Permisos del asistente por categoría. Las acciones de riesgo siempre piden confirmación.
Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Permisos por categoría"
            subtitle: "Lo desactivado no se ejecuta. Apagar, reiniciar, instalar y ejecutar comandos siempre piden confirmación."
        }
        Repeater {
            model: S.PERMISSION_CATEGORIES
            delegate: SettingsRow {
                required property var modelData
                title: modelData.text.split(":")[0]
                subtitle: modelData.text.split(":").slice(1).join(":").trim()
                GlassSwitch {
                    checked: Assistant.permissions[modelData.value] === true
                    onToggled: Assistant.setPermission(modelData.value, !checked)
                }
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Historial"
            subtitle: Assistant.history.length + " entradas en ~/.config/hyprintosh/assistant.json"
            GlassButton { text: "Borrar"; onClicked: Assistant.clearHistory() }
        }
    }
}
