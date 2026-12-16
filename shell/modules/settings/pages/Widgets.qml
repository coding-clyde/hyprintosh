import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    function set(id, on) {
        const o = Object.assign({}, Settings.options.widgetsOn);
        o[id] = on;
        Settings.options.widgetsOn = o;
    }

    SettingsGroup {
        width: parent.width
        Repeater {
            model: [
                { id: "clock", t: "Reloj", s: "Hora y fecha" },
                { id: "calendar", t: "Calendario", s: "Mes actual, semana desde el lunes" },
                { id: "media", t: "Multimedia", s: "Reproductor activo (MPRIS), incluido el del móvil con KDE Connect" },
                { id: "system", t: "Sistema", s: "CPU y memoria en tiempo real" }
            ]
            delegate: SettingsRow {
                required property var modelData
                title: modelData.t
                subtitle: modelData.s
                GlassSwitch {
                    checked: Settings.options.widgetsOn[modelData.id] === true
                    onToggled: set(modelData.id, !checked)
                }
            }
        }
        SettingsRow {
            title: "Posición"
            subtitle: "Arrastra cada widget por el escritorio; se recuerda su sitio."
            GlassButton { text: "Restablecer"; onClicked: Settings.options.widgetPositions = ({}) }
        }
    }
}
