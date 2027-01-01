import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Teclado y ratón. Ajustes > Teclado escribe ~/.config/hypr/config/hyprintosh-input.lua,
// que hyprintosh.lua carga; luego se recarga Hyprland.
Column {
    spacing: 16

    property string detectedLayout: ""

    Process {
        id: detect
        command: ["hyprctl", "-j", "getoption", "input:kb_layout"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { detectedLayout = JSON.parse(text).str ?? "" } catch (e) { detectedLayout = "" }
            }
        }
    }

    // Cada recarga relee toda la configuración de Hyprland: se espera a que el deslizador se quede quieto.
    Timer { id: writeLater; interval: 400; onTriggered: write() }
    Component.onDestruction: if (writeLater.running) write()
    function apply() { writeLater.restart() }

    // Escribe el fichero con los valores como argumentos (nada de texto del usuario dentro del script).
    function write() {
        const layout = Settings.options.kbLayout !== "" ? Settings.options.kbLayout : detectedLayout;
        Quickshell.execDetached(["sh", "-c", `
            f="$HOME/.config/hypr/config/hyprintosh-input.lua"
            case "$1" in ""|*[!a-z,]*) exit 1 ;; esac
            mkdir -p "$(dirname "$f")"
            printf '%s\\n' '-- Generado por Ajustes > Teclado y ratón. Cambia los ajustes desde Hyprintosh.' 'hl.config({' '  input = {' \\
              "    kb_layout = \\"$1\\"," "    repeat_rate = $2," "    repeat_delay = $3," "    sensitivity = $4," \\
              "    natural_scroll = $5," '    touchpad = {' "      natural_scroll = $6," '    },' '  },' '})' > "$f.tmp" && mv "$f.tmp" "$f"
            hyprctl reload >/dev/null 2>&1 || true`,
            "sh", layout, String(Settings.options.kbRepeatRate), String(Settings.options.kbRepeatDelay),
            String(Settings.options.mouseSensitivity), Settings.options.mouseNaturalScroll ? "true" : "false",
            Settings.options.touchNaturalScroll ? "true" : "false"]);
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Distribución de teclado"
            subtitle: /^([a-z]+(,[a-z]+)*)?$/.test(Settings.options.kbLayout)
                ? "Códigos separados por comas, por ejemplo es o us,es. Vacío usa la de Hyprland."
                : "Código no válido: usa letras separadas por comas, por ejemplo es o us,es."
            GlassField {
                text: Settings.options.kbLayout
                placeholder: detectedLayout !== "" ? detectedLayout : "us"
                onCommitted: value => {
                    text = value.toLowerCase().replace(/\s+/g, "");     // «es, US» vale
                    Settings.options.kbLayout = text;
                    apply();
                }
            }
        }

        SettingsRow {
            title: "Velocidad de repetición"
            subtitle: "Caracteres por segundo al mantener una tecla."
            Label { text: Settings.options.kbRepeatRate + " /s" }
            GlassSlider {
                from: 10
                to: 60
                value: Settings.options.kbRepeatRate
                onMoved: v => { Settings.options.kbRepeatRate = Math.round(v); apply(); }
            }
        }

        SettingsRow {
            title: "Retraso antes de repetir"
            Label { text: Settings.options.kbRepeatDelay + " ms" }
            GlassSlider {
                from: 150
                to: 800
                value: Settings.options.kbRepeatDelay
                onMoved: v => { Settings.options.kbRepeatDelay = Math.round(v / 10) * 10; apply(); }
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Velocidad del puntero"
            subtitle: "De -1 (lento) a 1 (rápido)."
            Label { text: Settings.options.mouseSensitivity.toFixed(1) }
            GlassSlider {
                from: -1
                to: 1
                value: Settings.options.mouseSensitivity
                onMoved: v => { Settings.options.mouseSensitivity = Math.round(v * 10) / 10; apply(); }
            }
        }

        SettingsRow {
            title: "Scroll natural con el ratón"
            subtitle: "El contenido sigue al dedo, como en macOS."
            GlassSwitch {
                checked: Settings.options.mouseNaturalScroll
                onToggled: { Settings.options.mouseNaturalScroll = !Settings.options.mouseNaturalScroll; apply(); }
            }
        }

        SettingsRow {
            title: "Scroll natural en el touchpad"
            GlassSwitch {
                checked: Settings.options.touchNaturalScroll
                onToggled: { Settings.options.touchNaturalScroll = !Settings.options.touchNaturalScroll; apply(); }
            }
        }
    }
}
