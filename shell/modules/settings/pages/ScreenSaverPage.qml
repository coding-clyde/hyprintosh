import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Salvapantallas: activación, tiempo, estilo, carpeta de fotos y bloqueo al salir.
Column {
    id: page
    spacing: 16

    property string folderNotice: ""

    Process {
        id: dirCheck
        property string target: ""
        command: ["test", "-d", target]
        onExited: code => {
            if (code === 0) {
                ScreenSaver.config.photosFolder = target;
                folderField.text = "";
                page.folderNotice = "";
            } else {
                page.folderNotice = "No existe la carpeta: " + target;
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Salvapantallas"
            subtitle: "Se activa tras la inactividad indicada. No se activa con el modo juego o presentación."
            GlassSwitch {
                checked: ScreenSaver.config.enabled
                onToggled: ScreenSaver.config.enabled = !ScreenSaver.config.enabled
            }
        }
        SettingsRow {
            title: "Activar tras"
            Choice {
                model: [{ value: 5, text: "5 min" }, { value: 10, text: "10 min" }, { value: 30, text: "30 min" }, { value: 60, text: "1 h" }]
                current: ScreenSaver.config.minutes
                onPicked: v => ScreenSaver.config.minutes = v
            }
        }
        SettingsRow {
            title: "Estilo"
            subtitle: "Reloj grande, fotos con transición o aurora boreal (shader propio)."
            Choice {
                model: [{ value: "clock", text: "Reloj" }, { value: "photos", text: "Fotos" }, { value: "aurora", text: "Aurora" }]
                current: ScreenSaver.config.style
                onPicked: v => ScreenSaver.config.style = v
            }
        }
        SettingsRow {
            title: "Bloquear al salir"
            subtitle: "Al cerrar el salvapantallas se bloquea la sesión (hyprlock)."
            GlassSwitch {
                checked: ScreenSaver.config.lockOnExit
                onToggled: ScreenSaver.config.lockOnExit = !ScreenSaver.config.lockOnExit
            }
        }
        SettingsRow {
            title: "Vista previa"
            subtitle: ScreenSaver.notice !== "" ? ScreenSaver.notice : "Muestra el salvapantallas ahora. Cualquier tecla o movimiento lo cierra."
            GlassButton { text: "Probar"; onClicked: ScreenSaver.show() }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Carpeta de fotos"
            subtitle: (page.folderNotice !== "" ? page.folderNotice : "Actual: " + ScreenSaver.photosFolder)
                      + (ScreenSaver.config.photosFolder === "" ? " (por defecto)" : "")
            GlassField {
                id: folderField
                width: 240
                placeholder: "~/Imágenes/fondos"
                onAccepted: setButton.clicked()
            }
            GlassButton {
                id: setButton
                text: "Usar"
                enabled: folderField.text.trim() !== "" && !dirCheck.running
                onClicked: {
                    let p = folderField.text.trim();
                    if (p.startsWith("~")) p = Files.home + p.slice(1);
                    if (p.length > 1 && p.endsWith("/")) p = p.slice(0, -1);
                    dirCheck.target = p;
                    dirCheck.running = true;
                }
            }
            GlassButton {
                text: "Por defecto"
                enabled: ScreenSaver.config.photosFolder !== ""
                onClicked: ScreenSaver.config.photosFolder = ""
            }
        }
    }
}
