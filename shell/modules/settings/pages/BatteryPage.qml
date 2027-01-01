import Quickshell.Services.UPower
import QtQuick
import qs.components
import qs.services

Column {
    id: page
    spacing: 16

    readonly property var battery: UPower.displayDevice
    readonly property bool present: battery !== null && battery.isPresent

    function duration(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        const total = Math.round(seconds / 60);      // redondear antes de partir: evita «1 h 60 min»
        return Math.floor(total / 60) + " h " + (total % 60) + " min";
    }

    Label {
        visible: !page.present
        text: "Este equipo no tiene batería."
        color: Theme.textSecondary
    }

    SettingsGroup {
        width: parent.width
        visible: page.present

        SettingsRow {
            title: "Carga"
            Label { text: page.present ? Math.round(page.battery.percentage * 100) + "%" : "" }
        }

        SettingsRow {
            title: page.present && page.battery.state === UPowerDeviceState.Charging ? "Tiempo hasta la carga completa" : "Tiempo restante"
            visible: text !== ""
            readonly property string text: page.present
                ? page.duration(page.battery.state === UPowerDeviceState.Charging ? page.battery.timeToFull : page.battery.timeToEmpty) : ""
            Label { text: parent.parent.text }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Modo de energía"
            subtitle: "Requiere power-profiles-daemon."
            Choice {
                // Sin perfil de rendimiento en el equipo, esa opción no hacía nada.
                model: [
                    { value: PowerProfile.PowerSaver, text: "Ahorro" },
                    { value: PowerProfile.Balanced, text: "Equilibrado" },
                    { value: PowerProfile.Performance, text: "Rendimiento" }
                ].filter(m => m.value !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
                current: PowerProfiles.profile
                onPicked: value => PowerProfiles.profile = value
            }
        }
    }
}
