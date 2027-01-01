import Quickshell
import Quickshell.Io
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
            id: fetchRepeater
            model: [
                { key: "title", label: "Usuario y equipo" }, { key: "os", label: "Sistema operativo" },
                { key: "host", label: "Modelo del equipo" }, { key: "kernel", label: "Kernel" },
                { key: "uptime", label: "Tiempo encendido" }, { key: "packages", label: "Paquetes" },
                { key: "shell", label: "Shell" }, { key: "display", label: "Resolución" },
                { key: "de", label: "Entorno (Hyprintosh)" }, { key: "wm", label: "Compositor" },
                { key: "terminal", label: "Terminal" }, { key: "cpu", label: "Procesador" },
                { key: "gpu", label: "Gráficos" }, { key: "memory", label: "Memoria" }
            ]
            // Siempre en el orden de la lista, aunque se vuelva a activar uno.
            readonly property var order: model.map(m => m.key)
            delegate: SettingsRow {
                required property var modelData
                title: "Fetch: " + modelData.label
                GlassSwitch {
                    checked: Settings.options.fetchModules.split(",").indexOf(modelData.key) >= 0
                    onToggled: {
                        const list = Settings.options.fetchModules.split(",").filter(x => x !== "");
                        const on = list.indexOf(modelData.key) >= 0;
                        Settings.options.fetchModules = fetchRepeater.order
                            .filter(x => x === modelData.key ? !on : list.indexOf(x) >= 0).join(",");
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

    // Importar: solo se pisa settings.json si el archivo es un JSON de ajustes, y antes se guarda una copia.
    Process {
        id: importSource
        command: ["cat", "--", Files.documentsDir + "/hyprintosh-ajustes.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                let valid = false;
                try {
                    const data = JSON.parse(text);
                    valid = data !== null && typeof data === "object" && !Array.isArray(data);
                } catch (e) {}
                const current = Quickshell.env("HOME") + "/.config/hyprintosh/settings.json";
                Quickshell.execDetached(valid
                    ? ["sh", "-c", 'cp -f -- "$1" "$1.bak"; cp -- "$2" "$1" && notify-send "Ajustes importados" || notify-send "No se pudo importar" "Revisa $2"',
                       "sh", current, importSource.command[2]]
                    : ["notify-send", "No se pudo importar", "Falta hyprintosh-ajustes.json en " + Files.documentsDir + " o no es válido."]);
            }
        }
    }

    // Escribe ~/.config/hyprintosh/fetch.conf y regenera la configuración de fastfetch.
    function writeFetch() {
        Quickshell.execDetached(["sh", "-c",
            'mkdir -p "$HOME/.config/hyprintosh" && printf "modules=%s\\ncustom=%s\\n" "$1" "$2" > "$HOME/.config/hyprintosh/fetch.conf" && "$HOME/.local/bin/hyprintosh-fetch" --write',
            "sh", Settings.options.fetchModules, Settings.options.fetchCustom]);
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Carpeta de capturas"
            subtitle: "Vacío = carpeta Screenshots dentro de Imágenes."
            GlassField {
                text: Settings.options.screenshotDir
                placeholder: Files.picturesDir.replace(Files.home, "~") + "/Screenshots"
                onCommitted: value => Settings.options.screenshotDir = Files.expandHome(value)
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
                    'mkdir -p "$2" && cp -- "$1" "$2/hyprintosh-ajustes.json" && notify-send "Ajustes exportados" "$2/hyprintosh-ajustes.json" || notify-send "No se pudo exportar" "Revisa la carpeta $2"',
                    "sh", Quickshell.env("HOME") + "/.config/hyprintosh/settings.json", Files.documentsDir])
            }
        }

        SettingsRow {
            title: "Importar ajustes"
            subtitle: "Carga Documentos/hyprintosh-ajustes.json y sustituye los ajustes actuales (guarda una copia en settings.json.bak)."
            GlassButton {
                text: "Importar"
                onClicked: importSource.running = true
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
