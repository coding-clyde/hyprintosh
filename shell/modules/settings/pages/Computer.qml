import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Nombre del equipo con hostnamectl (pide permiso con pkexec).
Column {
    spacing: 16

    property string host: ""
    property string status: ""

    Process {
        id: readHost
        command: ["hostnamectl", "hostname"]
        running: true
        stdout: StdioCollector { onStreamFinished: host = text.trim() }
    }

    Process {
        id: setHost
        onExited: code => {
            status = code === 0 ? "Nombre cambiado. Se aplica al reiniciar algunas apps." : "No se pudo cambiar (¿cancelado?)";
            readHost.running = true;
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Usuario"
            subtitle: "Cuenta con la que has iniciado sesión."
            Label { text: Quickshell.env("USER") }
        }

        SettingsRow {
            title: "Nombre del equipo"
            subtitle: status !== "" ? status : "Solo letras, números y guiones."
            GlassField {
                text: host
                placeholder: "mi-equipo"
                onCommitted: value => {
                    const v = value.trim();
                    if (v === "" || v === host) return;
                    if (!/^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(v)) { status = "Nombre no válido"; return; }
                    status = "";
                    setHost.command = ["pkexec", "hostnamectl", "set-hostname", v];
                    setHost.running = true;
                }
            }
        }
    }
}
