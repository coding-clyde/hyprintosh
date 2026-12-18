import QtQuick
import qs.components
import qs.services
import "../../widgets/widgetTypes.js" as WT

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

    SettingsGroup {
        width: parent.width
        SettingsRow {
            title: "Añadir widget"
            subtitle: "Cada copia es independiente. Máximo 30. Se guardan en widgets.json."
        }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: WT.typeIds()
                delegate: GlassButton {
                    required property var modelData
                    text: "+ " + WT.TYPES[modelData].label
                    enabled: WidgetStore.instances.length < 30
                    onClicked: WidgetStore.add(modelData)
                }
            }
        }
    }

    SettingsGroup {
        width: parent.width
        Repeater {
            model: WidgetStore.instances
            delegate: SettingsRow {
                required property var modelData
                readonly property var info: WT.TYPES[modelData.type]
                title: info.label
                subtitle: "Escala, opacidad y posición X/Y"
                Column {
                    spacing: 6
                    Row {
                        spacing: 6
                        Choice {
                            visible: info.styles !== undefined
                            model: (info.styles || []).map(s => ({ value: s, text: s }))
                            current: modelData.style
                            onPicked: value => WidgetStore.update(modelData.id, { style: value })
                        }
                        Choice {
                            model: WT.SCALES.map(v => ({ value: v, text: Math.round(v * 100) + " %" }))
                            current: modelData.scale
                            onPicked: value => WidgetStore.update(modelData.id, { scale: value })
                        }
                        Choice {
                            model: WT.OPACITIES.map(v => ({ value: v, text: Math.round(v * 100) + " %" }))
                            current: modelData.opacity
                            onPicked: value => WidgetStore.update(modelData.id, { opacity: value })
                        }
                    }
                    Row {
                        spacing: 6
                        GlassField {
                            id: fx
                            width: 90
                            placeholder: "X"
                            text: String(modelData.x)
                            onAccepted: WidgetStore.update(modelData.id, { x: parseInt(text) || 0 })
                        }
                        GlassField {
                            id: fy
                            width: 90
                            placeholder: "Y"
                            text: String(modelData.y)
                            onAccepted: WidgetStore.update(modelData.id, { y: parseInt(text) || 0 })
                        }
                        GlassButton { text: "Quitar"; onClicked: WidgetStore.remove(modelData.id) }
                    }
                }
            }
        }
        Label {
            visible: WidgetStore.instances.length === 0
            width: parent.width
            color: Theme.textSecondary
            text: "No hay widgets añadidos."
        }
    }
}
