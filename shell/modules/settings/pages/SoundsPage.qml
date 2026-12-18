import QtQuick
import qs.components
import qs.services

// Sonidos del sistema: activación general, volumen, un interruptor por evento y botón Probar.
Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Sonidos del sistema"
            subtitle: Settings.options.dnd
                ? "No molestar está activo: solo suenan los errores y la batería baja."
                : (Sounds.player ? "Reproductor: " + Sounds.player : "Falta un reproductor (pw-play, paplay o ffplay).")
            GlassSwitch {
                checked: Sounds.config.enabled
                onToggled: Sounds.config.enabled = !Sounds.config.enabled
            }
        }
        SettingsRow {
            title: "Volumen"
            Label { text: Math.round(Sounds.config.volume * 100) + "%"; color: Theme.textSecondary }
            GlassSlider {
                value: Sounds.config.volume
                onMoved: v => Sounds.config.volume = Math.round(v * 20) / 20
            }
        }
        SettingsRow {
            visible: Sounds.notice !== ""
            title: "Aviso"
            subtitle: Sounds.notice
        }
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: Sounds.eventList
            delegate: SettingsRow {
                required property string modelData
                title: Sounds.label(modelData)
                subtitle: modelData === "volume" ? "Desactivado por defecto: sonaría con cada cambio de volumen." : ""
                GlassButton { text: "Probar"; enabled: Sounds.config.enabled; onClicked: Sounds.play(modelData, true) }
                GlassSwitch {
                    checked: Sounds.config.events[modelData] === true
                    onToggled: {
                        const next = Object.assign({}, Sounds.config.events);
                        next[modelData] = !next[modelData];
                        Sounds.config.events = next;
                    }
                }
            }
        }
    }
}
