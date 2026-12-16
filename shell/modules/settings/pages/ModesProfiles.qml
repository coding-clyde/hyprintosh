import QtQuick
import qs.components
import qs.services

// Modos de uso, perfiles de escritorio, Snap y Monitor de actividad.
Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Modo juego"
            subtitle: "Sin animaciones, desenfoque ni sombras; cristal apagado; rendimiento máximo (power-profiles-daemon); No molestar; sin suspensión."
            GlassSwitch { checked: GameMode.mode === "game"; onToggled: GameMode.toggle("game") }
        }
        SettingsRow {
            title: "Modo presentación"
            subtitle: "No molestar, sin suspensión ni salvapantallas y widgets ocultos."
            GlassSwitch { checked: GameMode.mode === "presentation"; onToggled: GameMode.toggle("presentation") }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Perfil actual"
            subtitle: Profiles.active !== "" ? Profiles.active : "Ninguno"
            GlassField { id: nameField; placeholder: "Nombre del perfil"; width: 180 }
            GlassButton { text: "Guardar actual"; onClicked: { if (Profiles.save(nameField.text)) nameField.text = ""; } }
        }
        Repeater {
            model: Profiles.names
            delegate: SettingsRow {
                required property string modelData
                title: modelData
                subtitle: Profiles.active === modelData ? "En uso" : ""
                GlassButton { text: "Aplicar"; onClicked: Profiles.apply(modelData) }
                GlassButton { text: "Eliminar"; onClicked: Profiles.remove(modelData) }
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Monitor de actividad"
            subtitle: "Procesos, CPU, memoria, GPU y sensores (SUPER+ALT+Escape)."
            GlassButton { text: "Abrir"; onClicked: ActivityMonitor.toggle() }
        }
        SettingsRow {
            title: "Snap de ventanas"
            subtitle: "SUPER+ALT+←/→/↑/↓ mitades (repite para dos tercios y tercio) · +U/I/J/K cuartos · +E/R/T tercios · +C centrar · +Enter maximizar."
            Label { text: Snap.status === "" ? "" : Snap.status; color: Theme.textSecondary }
        }
    }
}
