import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Stage Manager"
            subtitle: "Muestra solo la aplicación activa y aparta las demás a una franja lateral. Usa el espacio especial «stage» de Hyprland."
            GlassSwitch {
                checked: Settings.options.stageManager
                onToggled: Stage.toggle()
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Ventanas apartadas"
            subtitle: Stage.groups.length === 0 ? "Ninguna" : Stage.groups.map(g => g.cls).join(", ")
            GlassButton { text: "Traer todas"; enabled: Stage.groups.length > 0; onClicked: Stage.releaseAll() }
        }
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Theme.textSecondary
        text: "Las ventanas apartadas siguen abiertas: están en el espacio de trabajo especial «stage». Al desactivar el Stage Manager vuelven todas al escritorio actual."
    }
}
