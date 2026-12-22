import Quickshell.Io
import Quickshell
import QtQuick
import qs.components
import qs.services

// Utilidad de discos (solo lectura): dispositivos con lsblk y espacio con df.
// No monta ni formatea nada: para eso usa una herramienta con confirmación.
FloatingWindow {
    id: win
    title: "Discos"
    visible: AppWindows.disksOpen
    color: Theme.windowColor
    implicitWidth: 680
    implicitHeight: 532
    onVisibleChanged: if (!visible) AppWindows.disksOpen = false

    property var rows: []   // { depth, name, type, size, fs, mount, used }

    Process {
        id: scan
        command: ["sh", "-c", "lsblk -J -o NAME,TYPE,SIZE,FSTYPE,MOUNTPOINT 2>/dev/null; echo; df -h --output=target,size,used,pcent 2>/dev/null"]
        running: win.visible
        stdout: StdioCollector {
            onStreamFinished: {
                const i = text.indexOf("\n\n");
                const out = [];
                try {
                    const walk = (nodes, depth) => (nodes ?? []).forEach(n => {
                        out.push({ depth: depth, name: n.name, type: n.type, size: n.size ?? "", fs: n.fstype ?? "", mount: n.mountpoint ?? "", used: "" });
                        walk(n.children, depth + 1);
                    });
                    walk(JSON.parse(text.slice(0, i)).blockdevices, 0);
                } catch (e) { out.push({ depth: 0, name: "No se pudo leer lsblk", type: "", size: "", fs: "", mount: "", used: "" }) }
                const usage = text.slice(i).trim().split("\n").slice(1);
                const byMount = {};
                usage.forEach(l => { const p = l.trim().split(/\s+/); if (p.length >= 4) byMount[p[0]] = p[2] + " usados de " + p[1] + " (" + p[3] + ")" });
                out.forEach(r => { if (r.mount && byMount[r.mount]) r.used = byMount[r.mount] });
                win.rows = out;
            }
        }
    }

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    TitleBar { window: win }

    // Contenido, bajo la barra unificada.
    Item {
        anchors { fill: parent; topMargin: Theme.sidebarTop }

        ListView {
            anchors { fill: parent; margins: 16 }
            clip: true
            spacing: 4
            model: win.rows
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: 40
                radius: 8
                color: Theme.card
                Row {
                    anchors { left: parent.left; leftMargin: 12 + modelData.depth * 20; verticalCenter: parent.verticalCenter }
                    spacing: 12
                    Label { text: modelData.name; font.bold: modelData.depth === 0; width: 150; elide: Text.ElideRight }
                    Label { text: modelData.type; color: Theme.textSecondary; width: 60 }
                    Label { text: modelData.size; width: 70 }
                    Label { text: modelData.fs; color: Theme.textSecondary; width: 70 }
                    Label { text: modelData.mount; width: 170; elide: Text.ElideRight }
                }
                Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: modelData.used; font.pixelSize: 11; color: Theme.textSecondary }
            }
        }
    }

    WindowRim {}
}
