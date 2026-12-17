import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Aplicaciones que se abren al iniciar sesión: ficheros .desktop en ~/.config/autostart.
// Quitar una mueve el fichero a ~/.config/hyprintosh/backups/autostart (no se borra).
Column {
    spacing: 16

    property var items: []       // [{ file, name }]
    readonly property string dir: Quickshell.env("HOME") + "/.config/autostart"

    Process {
        id: list
        command: ["sh", "-c", 'd="$1"; mkdir -p "$d"; for f in "$d"/*.desktop; do [ -e "$f" ] || continue; n=$(sed -n "s/^Name=//p" "$f" | head -n1); printf "%s|%s\\n" "$(basename "$f")" "$n"; done', "sh", dir]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                items = text.split("\n").filter(l => l.includes("|")).map(l => {
                    const i = l.indexOf("|");
                    return { file: l.slice(0, i), name: l.slice(i + 1) };
                });
            }
        }
    }

    Process {
        id: action
        onExited: list.running = true
    }

    function remove(file) {
        action.command = ["sh", "-c", 'mkdir -p "$3" && mv -- "$1/$2" "$3/"', "sh", dir, file,
            Quickshell.env("HOME") + "/.config/hyprintosh/backups/autostart"];
        action.running = true;
    }

    function add(name, cmd) {
        const slug = name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
        if (slug === "" || cmd.trim() === "") return;
        action.command = ["sh", "-c", 'mkdir -p "$1" && printf "[Desktop Entry]\\nType=Application\\nName=%s\\nExec=%s\\nX-GNOME-Autostart-enabled=true\\n" "$2" "$3" > "$1/$4.desktop"',
            "sh", dir, name.trim(), cmd.trim(), slug];
        action.running = true;
        nameField.text = "";
        cmdField.text = "";
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: items
            delegate: SettingsRow {
                required property var modelData
                title: modelData.name !== "" ? modelData.name : modelData.file
                subtitle: modelData.file
                GlassButton { text: "Quitar"; onClicked: remove(modelData.file) }
            }
        }

        SettingsRow {
            title: "Añadir aplicación"
            subtitle: "Nombre y comando, por ejemplo: Terminal y kitty."
            Row {
                spacing: 6
                GlassField { id: nameField; width: 120; placeholder: "Nombre" }
                GlassField { id: cmdField; width: 160; placeholder: "Comando" }
                GlassButton { text: "Añadir"; onClicked: add(nameField.text, cmdField.text) }
            }
        }
    }
}
