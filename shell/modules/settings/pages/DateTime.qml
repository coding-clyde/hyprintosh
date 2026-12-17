import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Zona horaria con timedatectl (pide permiso con pkexec). El formato del reloj va en la barra.
Column {
    spacing: 16

    property string zone: ""
    property string status: ""

    Process {
        id: readZone
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]
        running: true
        stdout: StdioCollector { onStreamFinished: zone = text.trim() }
    }

    Process {
        id: setZone
        property string target: ""
        onExited: code => {
            status = code === 0 ? "Zona horaria cambiada" : "No se pudo cambiar (¿cancelado?)";
            readZone.running = true;
        }
    }

    function applyZone(z) {
        // Solo nombres tipo Europe/Madrid o UTC: evita argumentos raros.
        if (!/^[A-Za-z_]+(\/[A-Za-z0-9_+-]+)*$/.test(z)) { status = "Zona no válida"; return; }
        status = "";
        setZone.command = ["pkexec", "timedatectl", "set-timezone", z];
        setZone.running = true;
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Zona horaria"
            subtitle: status !== "" ? status : "Por ejemplo Europe/Madrid. Pide tu contraseña con pkexec."
            GlassField {
                text: zone
                placeholder: "Europe/Madrid"
                onCommitted: value => { if (value.trim() !== zone) applyZone(value.trim()); }
            }
        }

        SettingsRow {
            title: "Formato de hora"
            subtitle: "Cambia el reloj de la barra. Los segundos se activan en Ajustes > General."
            Choice {
                model: [{ value: "24", text: "24 h" }, { value: "12", text: "12 h" }]
                current: Settings.options.clockFormat.indexOf("HH") >= 0 ? "24" : "12"
                onPicked: v => Settings.options.clockFormat = "ddd d MMM  " + (v === "24" ? "HH:mm" : "h:mm AP")
            }
        }
    }
}
