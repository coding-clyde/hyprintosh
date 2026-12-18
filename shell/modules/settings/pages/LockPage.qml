import QtQuick
import qs.components
import qs.services

// Bloqueo de pantalla: hyprlock (por defecto) o el bloqueo propio de la shell (experimental).
Column {
    id: page
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Bloqueo propio de la shell"
            subtitle: "Desactivado: se usa hyprlock. Activado: la shell dibuja su propia pantalla de bloqueo (experimental)."
            GlassSwitch {
                checked: LockScreen.config.custom
                onToggled: LockScreen.config.custom = !LockScreen.config.custom
            }
        }
        SettingsRow {
            title: "Probar bloqueo"
            subtitle: "Bloquea 10 segundos con la pantalla propia y se desbloquea solo."
            GlassButton {
                text: "Probar"
                onClicked: LockScreen.startTest()
            }
        }
        SettingsRow {
            title: "hyprlock"
            subtitle: System.tools["hyprlock"] === true ? "Instalado." : "No instalado: sudo pacman -S hyprlock"
            Label { text: System.tools["hyprlock"] === true ? "Sí" : "No"; color: Theme.textSecondary }
        }
    }

    Label {
        width: parent.width
        wrapMode: Text.WordWrap
        visible: LockScreen.notice !== ""
        color: Theme.textSecondary
        font.pixelSize: 12
        text: LockScreen.notice
    }

    Label {
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.textSecondary
        font.pixelSize: 12
        text: "Si la shell se cuelga con la sesión bloqueada, consulta docs/bloqueo.md (recuperación desde otra TTY)."
    }
}
