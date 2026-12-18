import Quickshell
import QtQuick
import qs.components
import qs.services

Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Reducir animaciones"
            subtitle: "Quita las transiciones de la shell (Launchpad, Mission Control, paneles). Útil con poca GPU o si te molestan."
            GlassSwitch {
                checked: Settings.options.reduceMotion
                onToggled: Settings.options.reduceMotion = !Settings.options.reduceMotion
            }
        }

        SettingsRow {
            title: "Mostrar porcentaje de batería"
            subtitle: "Muestra el número junto al icono de batería de la barra de menús."
            GlassSwitch {
                checked: Settings.options.batteryPercent
                onToggled: Settings.options.batteryPercent = !Settings.options.batteryPercent
            }
        }

        SettingsRow {
            title: "Mostrar segundos en el reloj"
            subtitle: "El reloj de la barra se actualiza cada segundo. Consume algo más de CPU."
            GlassSwitch {
                checked: Settings.options.clockSeconds
                onToggled: Settings.options.clockSeconds = !Settings.options.clockSeconds
            }
        }

        SettingsRow {
            title: "Tamaño de texto en Notas"
            Label { text: Settings.options.notesFontSize + " px" }
            GlassSlider {
                from: 11
                to: 24
                value: Settings.options.notesFontSize
                onMoved: v => Settings.options.notesFontSize = Math.round(v)
            }
        }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Bloquear tras inactividad"
            subtitle: "Bloquea la sesión con hyprlock cuando no hay actividad. Usa hypridle."
            GlassButton {
                text: Settings.options.autoLockMinutes === 0 ? "Nunca" : Settings.options.autoLockMinutes + " min"
                onClicked: {
                    const opts = [0, 5, 10, 15, 30];
                    Settings.options.autoLockMinutes = opts[(opts.indexOf(Settings.options.autoLockMinutes) + 1) % opts.length];
                    Quickshell.execDetached(["sh", "-c", AutoLock.script, "sh", String(Settings.options.autoLockMinutes)]);
                }
            }
        }
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: [
                { key: "host", label: "Usuario y equipo" }, { key: "os", label: "Sistema operativo" },
                { key: "kernel", label: "Kernel" }, { key: "wm", label: "Compositor (Hyprland)" },
                { key: "memory", label: "Memoria" }, { key: "uptime", label: "Tiempo encendido" },
                { key: "shell", label: "Shell" }
            ]
            delegate: SettingsRow {
                required property var modelData
                title: "Fetch: " + modelData.label
                GlassSwitch {
                    checked: Settings.options.fetchFields.split(",").indexOf(modelData.key) >= 0
                    onToggled: {
                        let list = Settings.options.fetchFields.split(",").filter(x => x !== "");
                        list = list.indexOf(modelData.key) >= 0 ? list.filter(x => x !== modelData.key) : list.concat([modelData.key]);
                        Settings.options.fetchFields = list.join(",");
                        writeFetch();
                    }
                }
            }
        }

        SettingsRow {
            title: "Línea personalizada del fetch"
            subtitle: "Texto libre que aparece al final del fetch de la terminal."
            GlassField {
                text: Settings.options.fetchCustom
                placeholder: "Mi Hyprintosh"
                onCommitted: value => { Settings.options.fetchCustom = value.trim(); writeFetch(); }
            }
        }
    }

    // Escribe ~/.config/hyprintosh/fetch.conf, que lee terminal/hyprintosh-fetch.
    function writeFetch() {
        Quickshell.execDetached(["sh", "-c",
            'mkdir -p "$HOME/.config/hyprintosh" && printf "fields=%s\\ncustom=%s\\n" "$1" "$2" > "$HOME/.config/hyprintosh/fetch.conf"',
            "sh", Settings.options.fetchFields, Settings.options.fetchCustom]);
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Carpeta de capturas"
            subtitle: "Vacío = ~/Pictures/Screenshots."
            GlassField {
                text: Settings.options.screenshotDir
                placeholder: "~/Pictures/Screenshots"
                onCommitted: value => Settings.options.screenshotDir = value.trim().replace(/^~\//, Quickshell.env("HOME") + "/")
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Exportar ajustes"
            subtitle: "Guarda una copia de los ajustes de Hyprintosh en Documentos/hyprintosh-ajustes.json."
            GlassButton {
                text: "Exportar"
                onClicked: Quickshell.execDetached(["sh", "-c",
                    'cp -- "$1" "${XDG_DOCUMENTS_DIR:-$HOME/Documents}/hyprintosh-ajustes.json"',
                    "sh", Quickshell.env("HOME") + "/.config/hyprintosh/settings.json"])
            }
        }

        SettingsRow {
            title: "Importar ajustes"
            subtitle: "Carga Documentos/hyprintosh-ajustes.json y sustituye los ajustes actuales."
            GlassButton {
                text: "Importar"
                onClicked: Quickshell.execDetached(["sh", "-c",
                    'cp -- "${XDG_DOCUMENTS_DIR:-$HOME/Documents}/hyprintosh-ajustes.json" "$1"',
                    "sh", Quickshell.env("HOME") + "/.config/hyprintosh/settings.json"])
            }
        }

        SettingsRow {
            title: "Restablecer apariencia"
            subtitle: "Vuelve a la transparencia, el acento, el modo de rendimiento y el Liquid Glass por defecto."
            GlassButton {
                text: "Restablecer"
                onClicked: {
                    Settings.options.glassTransparency = 0;
                    Settings.options.accentName = "blue";
                    Settings.options.performanceMode = false;
                    Settings.options.liquidGlass = true;
                    Settings.options.reduceTransparency = false;
                    Settings.options.highContrast = false;
                }
            }
        }
    }
}
