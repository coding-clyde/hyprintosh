import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Modo oscuro"
            subtitle: "También se aplica a las aplicaciones GTK si hay gsettings."
            GlassSwitch {
                checked: Theme.dark
                onToggled: Theme.setDark(!Theme.dark)
            }
        }

        SettingsRow {
            title: "Color de acento"
            subtitle: "Se usa en los controles de la shell y, si GNOME lo soporta, en las apps GTK."
            Row {
                spacing: 8
                Repeater {
                    model: Object.keys(Theme.accentPalette)
                    delegate: Rectangle {
                        id: swatch
                        required property string modelData
                        width: 20
                        height: 20
                        radius: 10
                        color: Theme.dark ? Theme.accentPalette[modelData].dark : Theme.accentPalette[modelData].light
                        border.width: Settings.options.accentName === modelData ? 2 : 0
                        border.color: Theme.text
                        Squish { target: swatch; pressed: swatchTap.pressed; pressGrow: 0.18; pressFlatten: 0 }
                        TapHandler { id: swatchTap; onTapped: Theme.setAccent(swatch.modelData) }
                    }
                }
            }
        }

        SettingsRow {
            title: "Modo de rendimiento"
            subtitle: "Mantiene el cristal, la transparencia y el desenfoque, pero recalcula el fondo de los controles solo cuando se mueven. Ahorra CPU y GPU."
            GlassSwitch {
                checked: Settings.options.performanceMode
                onToggled: Settings.options.performanceMode = !Settings.options.performanceMode
            }
        }

        SettingsRow {
            title: "Liquid Glass en ventanas"
            subtitle: "Ventanas translúcidas con cristal real (necesita el plugin hyprglass: scripts/install.sh). Si lo desactivas, las ventanas vuelven a ser opacas."
            GlassSwitch {
                checked: Settings.options.liquidGlass
                onToggled: Settings.options.liquidGlass = !Settings.options.liquidGlass
            }
        }

        SettingsRow {
            title: "Fuente"
            subtitle: "SF Pro si la instalas tú (ver docs/fuentes.md); si no, Inter."
            GlassField {
                text: Settings.options.fontFamily
                onCommitted: value => Settings.options.fontFamily = value
            }
        }

        SettingsRow {
            title: "Formato de fecha y hora"
            subtitle: "Formato de Qt, por ejemplo ddd d MMM  HH:mm"
            GlassField {
                text: Settings.options.clockFormat
                onCommitted: value => Settings.options.clockFormat = value
            }
        }

        SettingsRow {
            title: "Altura de la barra de menús"
            Label { text: Settings.options.barHeight + " px" }
            GlassSlider {
                from: 24
                to: 44
                value: Settings.options.barHeight
                onMoved: v => Settings.options.barHeight = Math.round(v)
            }
        }

        SettingsRow {
            title: "Liquid Glass"
            subtitle: "De transparente a tintado. En el centro, el aspecto por defecto."
            Label { text: "Transparente"; font.pixelSize: 11; color: Theme.textSecondary }
            GlassSlider {
                from: -0.45
                to: 0.45
                value: -Settings.options.glassTransparency
                // Cerca del centro se ajusta al valor por defecto.
                onMoved: v => Settings.options.glassTransparency = Math.abs(v) < 0.04 ? 0 : -Math.round(v * 100) / 100
            }
            Label { text: "Tintado"; font.pixelSize: 11; color: Theme.textSecondary }
        }
    }
}
