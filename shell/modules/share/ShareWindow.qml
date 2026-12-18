import Quickshell
import QtQuick
import qs.components
import qs.services

// Compartir (estilo AirDrop): elegir dispositivo, enviar archivos por ruta, continuar lo que tienes abierto
// y ver el historial de envíos y de archivos nuevos en Descargas.
FloatingWindow {
    id: win
    title: "Compartir"
    visible: Share.open
    color: Theme.windowColor
    implicitWidth: 820
    implicitHeight: 620

    onVisibleChanged: if (!visible) Share.open = false

    property string selectedId: ""
    property var paths: []

    // Si el dispositivo elegido deja de estar disponible, se elige el primero que sí lo está.
    readonly property var targets: Share.targets
    onTargetsChanged: if (!targets.some(d => d.id === selectedId)) selectedId = targets.length > 0 ? targets[0].id : ""

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    Flickable {
        anchors { fill: parent; margins: 16 }
        contentWidth: width
        contentHeight: content.height
        clip: true

        Row {
            id: content
            width: parent.width
            spacing: 16

            // ── Dispositivos ──
            Column {
                width: 250
                spacing: 8

                Label { text: "Dispositivos"; font.bold: true }
                Label {
                    visible: !KdeConnect.available
                    width: parent.width
                    wrapMode: Text.Wrap
                    color: Theme.textSecondary
                    text: KdeConnect.error !== "" ? KdeConnect.error : "Buscando dispositivos…"
                }
                Label {
                    visible: KdeConnect.available && KdeConnect.devices.length === 0
                    width: parent.width
                    wrapMode: Text.Wrap
                    color: Theme.textSecondary
                    text: "No hay dispositivos. Empareja uno en Ajustes → KDE Connect."
                }
                Repeater {
                    model: KdeConnect.devices
                    delegate: Rectangle {
                        id: dev
                        required property var modelData
                        readonly property var st: Share.statusOf(modelData)
                        width: parent.width
                        height: 44
                        radius: 8
                        color: win.selectedId === modelData.id ? Theme.accent : (devHit.containsMouse ? Theme.highlight : Theme.card)
                        Column {
                            anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 10 }
                            Label { text: dev.modelData.name; color: win.selectedId === dev.modelData.id ? "white" : Theme.text }
                            Label { text: dev.st.text; font.pixelSize: 11; color: win.selectedId === dev.modelData.id ? "white" : Theme.textSecondary }
                        }
                        MouseArea {
                            id: devHit
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: dev.st.canSend
                            onClicked: win.selectedId = dev.modelData.id
                        }
                    }
                }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    font.pixelSize: 11
                    color: Theme.textSecondary
                    text: "Observa " + Share.downloads + (Share.options.receive ? " y avisa de archivos nuevos." : " (desactivado en Ajustes).")
                }
            }

            // ── Envío y continuidad ──
            Column {
                width: parent.width - 250 - 16
                spacing: 10

                Label { text: "Archivos"; font.bold: true }
                GlassField {
                    id: pathField
                    width: parent.width
                    placeholder: "Ruta absoluta o file:// (Intro para añadir)"
                    onAccepted: {
                        const ps = Share.parseUris(text);
                        if (ps.length === 0) { Share.notice = "Escribe una ruta absoluta, por ejemplo /home/usuario/Descargas/foto.jpg."; return; }
                        win.paths = win.paths.concat(ps.filter(p => win.paths.indexOf(p) < 0));
                        text = "";
                        Share.notice = "";
                    }
                    onEscaped: Share.open = false
                }
                Repeater {
                    model: win.paths
                    delegate: SettingsRow {
                        required property string modelData
                        width: parent.width
                        title: modelData.split("/").pop()
                        subtitle: modelData
                        GlassButton { text: "Quitar"; onClicked: win.paths = win.paths.filter(p => p !== modelData) }
                    }
                }
                Row {
                    spacing: 8
                    GlassButton {
                        text: "Enviar archivos"
                        enabled: win.selectedId !== "" && win.paths.length > 0 && !Share.busy
                        onClicked: { if (Share.sendFiles(win.selectedId, win.paths)) win.paths = []; }
                    }
                    GlassButton { text: "Vaciar lista"; enabled: win.paths.length > 0; onClicked: win.paths = [] }
                }

                Label {
                    visible: Share.notice !== ""
                    width: parent.width
                    wrapMode: Text.Wrap
                    color: Theme.textSecondary
                    text: Share.notice
                }

                // Resultado por archivo del último envío
                Repeater {
                    model: Share.results
                    delegate: Label {
                        required property var modelData
                        width: parent.width
                        wrapMode: Text.Wrap
                        color: modelData.ok ? Theme.text : "#d94b4b"
                        text: (modelData.dir === "in" ? "↓ " : "↑ ") + modelData.name + ": " + modelData.text
                    }
                }

                Label { text: "Continuar aquí"; font.bold: true }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: Handoff.plan.kind === "none"
                        ? Handoff.plan.hint
                        : (Handoff.plan.label + ": " + Handoff.plan.items.map(i => i.label).join(", "))
                    color: Handoff.plan.kind === "none" ? Theme.textSecondary : Theme.text
                }
                GlassButton {
                    text: "Enviar a " + (KdeConnect.devices.find(d => d.id === win.selectedId)?.name ?? "dispositivo")
                    enabled: Handoff.plan.items.length > 0 && win.selectedId !== "" && !Share.busy
                    onClicked: Handoff.send(win.selectedId)
                }

                Label { text: "Historial"; font.bold: true }
                Label {
                    visible: Share.history.length === 0
                    color: Theme.textSecondary
                    text: "Todavía no hay envíos ni archivos nuevos."
                }
                Repeater {
                    model: Share.history.slice(0, 12)
                    delegate: Label {
                        required property var modelData
                        width: parent.width
                        elide: Text.ElideRight
                        font.pixelSize: 12
                        color: modelData.ok === false ? "#d94b4b" : Theme.textSecondary
                        text: Qt.formatDateTime(new Date(modelData.ts), "d MMM HH:mm") + "  "
                            + (modelData.dir === "in" ? "↓ " : "↑ ") + modelData.name + "  ·  " + modelData.text
                    }
                }
            }
        }
    }
}
