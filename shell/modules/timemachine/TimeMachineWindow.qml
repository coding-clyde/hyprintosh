import Quickshell
import QtQuick
import qs.components
import qs.services

// Time Machine: línea de tiempo de copias, examinador de archivos de cada copia, restaurar con confirmación y copiar ahora.
FloatingWindow {
    id: win
    title: "Time Machine"
    visible: TimeMachine.open
    color: Theme.windowColor
    implicitWidth: 960
    implicitHeight: 620

    onVisibleChanged: if (!visible) TimeMachine.open = false

    property string selSnap: ""          // sello de la copia examinada
    property string browseDir: ""        // ruta original dentro de la copia ("" = carpetas de origen)
    property int selEntry: -1
    property var confirmEntry: null      // entrada pendiente de confirmar la restauración
    property bool showDiff: false

    readonly property var snapsDesc: TimeMachine.snapshots.slice().reverse()
    readonly property string diffSource: browseDir !== "" ? browseDir : (TimeMachine.options.sources[0] || "")

    function openSnap(name) {
        selSnap = name;
        browseDir = "";
        selEntry = -1;
        TimeMachine.browse(name, "");
    }
    function enter(e) {
        browseDir = e.path;
        selEntry = -1;
        TimeMachine.browse(selSnap, e.path);
    }
    function upDir() {
        if (browseDir === "") return "";
        const parent = browseDir.split("/").slice(0, -1).join("/");
        const inSource = TimeMachine.options.sources.some(s => parent === s || parent.indexOf(s + "/") === 0);
        return inSource ? parent : "";
    }
    function goUp() {
        const p = upDir();
        browseDir = p;
        selEntry = -1;
        TimeMachine.browse(selSnap, p);
    }

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    // ---- cabecera ----
    Item {
        id: header
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        height: 36
        Label { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; font.bold: true; text: "Copias de seguridad" }
        Label {
            anchors { left: parent.left; leftMargin: 170; right: copyBtn.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            elide: Text.ElideRight
            color: Theme.textSecondary
            text: TimeMachine.busy ? TimeMachine.status : (TimeMachine.status !== "" ? TimeMachine.status : TimeMachine.options.lastStatus)
        }
        GlassButton {
            id: copyBtn
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "Copiar ahora"
            enabled: !TimeMachine.busy && TimeMachine.options.dest !== ""
            onClicked: TimeMachine.copyNow(false)
        }
    }

    // ---- línea de tiempo ----
    Rectangle {
        id: timeline
        anchors { left: parent.left; top: header.bottom; bottom: parent.bottom; margins: 16; topMargin: 8 }
        width: 270
        radius: 10
        color: Theme.card
        clip: true

        Label {
            id: tlHead
            anchors { left: parent.left; top: parent.top; margins: 12 }
            text: TimeMachine.snapshots.length + " copias"
            color: Theme.textSecondary
        }
        Label {
            visible: TimeMachine.snapshots.length === 0
            anchors { left: parent.left; right: parent.right; top: tlHead.bottom; margins: 12; topMargin: 10 }
            wrapMode: Text.WordWrap
            color: Theme.textSecondary
            text: TimeMachine.options.dest === "" ? "Aún no hay destino. Elígelo en Ajustes > Time Machine." : "Todavía no hay copias en este destino."
        }
        ListView {
            id: tl
            anchors { left: parent.left; right: parent.right; top: tlHead.bottom; bottom: parent.bottom; margins: 8; topMargin: 6 }
            clip: true
            spacing: 2
            model: win.snapsDesc
            delegate: Rectangle {
                required property string modelData
                required property int index
                width: ListView.view.width
                height: 44
                radius: 8
                color: win.selSnap === modelData ? Theme.accent : (th.hovered ? Theme.highlight : "transparent")
                Column {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                    Label { width: parent.width; elide: Text.ElideRight; color: win.selSnap === modelData ? "white" : Theme.text; text: TimeMachine.label(modelData) }
                    Label {
                        color: win.selSnap === modelData ? "white" : Theme.textSecondary
                        text: modelData === TimeMachine.latest ? "Más reciente" : (index === 0 ? "Más reciente" : "")
                        visible: text !== ""
                    }
                }
                HoverHandler { id: th }
                TapHandler { onTapped: win.openSnap(modelData) }
            }
        }
    }

    // ---- examinador ----
    Item {
        id: browser
        anchors { left: timeline.right; right: parent.right; top: header.bottom; bottom: parent.bottom; margins: 16; topMargin: 8; leftMargin: 14 }

        Item {
            id: toolbar
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 30
            GlassButton { id: upBtn; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "Subir"; enabled: win.selSnap !== "" && win.browseDir !== ""; onClicked: win.goUp() }
            Label {
                anchors { left: upBtn.right; leftMargin: 10; right: diffBtn.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                elide: Text.ElideLeft
                color: Theme.textSecondary
                text: win.selSnap === "" ? "Elige una copia a la izquierda" : (win.browseDir === "" ? "Carpetas de origen" : win.browseDir)
            }
            GlassButton {
                id: diffBtn
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: win.showDiff ? "Ocultar cambios" : "Cambios desde esta copia"
                enabled: win.selSnap !== "" && !TimeMachine.busy && win.diffSource !== ""
                onClicked: {
                    win.showDiff = !win.showDiff;
                    if (win.showDiff) TimeMachine.diff(win.selSnap, win.diffSource);
                }
            }
        }

        GlassField {
            id: search
            anchors { left: parent.left; top: toolbar.bottom; topMargin: 8 }
            width: 260
            placeholder: "Buscar por nombre en esta copia"
            enabled: win.selSnap !== ""
            onAccepted: TimeMachine.search(win.selSnap, text)
        }
        GlassButton {
            anchors { left: search.right; leftMargin: 8; verticalCenter: search.verticalCenter }
            text: "Restaurar…"
            enabled: win.selEntry >= 0 && !TimeMachine.busy
            onClicked: win.confirmEntry = TimeMachine.listing[win.selEntry]
        }

        // Lista de archivos
        Rectangle {
            id: fileBox
            visible: !win.showDiff
            anchors { left: parent.left; right: parent.right; top: search.bottom; bottom: parent.bottom; topMargin: 10 }
            radius: 10
            color: Theme.card
            clip: true

            ListView {
                id: files
                anchors { fill: parent; margins: 6 }
                clip: true
                model: TimeMachine.listing
                currentIndex: win.selEntry
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: 28
                    radius: 6
                    color: index === win.selEntry ? Theme.accent : (fh.hovered ? Theme.highlight : "transparent")
                    Row {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 8; rightMargin: 8 }
                        spacing: 10
                        Label { width: 18; text: modelData.type === "d" ? "▸" : "" ; color: index === win.selEntry ? "white" : Theme.textSecondary }
                        Label { width: 380; elide: Text.ElideRight; text: modelData.name; color: index === win.selEntry ? "white" : Theme.text }
                        Label { width: 90; horizontalAlignment: Text.AlignRight; color: index === win.selEntry ? "white" : Theme.textSecondary; text: modelData.type === "d" ? "" : TimeMachine.fmtBytes(modelData.size) }
                    }
                    HoverHandler { id: fh }
                    TapHandler {
                        onTapped: win.selEntry = index
                        onDoubleTapped: if (modelData.type === "d") win.enter(modelData)
                    }
                }
                Label {
                    anchors.centerIn: parent
                    visible: files.count === 0
                    color: Theme.textSecondary
                    text: win.selSnap === "" ? "" : "Carpeta vacía o no incluida en esta copia."
                }
            }
        }

        // Cambios desde la copia
        Rectangle {
            id: diffBox
            visible: win.showDiff
            anchors { left: parent.left; right: parent.right; top: search.bottom; bottom: parent.bottom; topMargin: 10 }
            radius: 10
            color: Theme.card
            clip: true

            ListView {
                anchors { fill: parent; margins: 6 }
                clip: true
                model: TimeMachine.diffItems
                delegate: Row {
                    required property var modelData
                    spacing: 10
                    height: 24
                    Label {
                        width: 130
                        color: modelData.kind === "modified" ? "#ff9f0a" : (modelData.kind === "newSince" ? Theme.accent : "#ff453a")
                        text: modelData.kind === "modified" ? "Cambiado" : (modelData.kind === "newSince" ? "Nuevo desde la copia" : "Borrado desde la copia")
                    }
                    Label { text: modelData.path; elide: Text.ElideMiddle; width: 520 }
                }
                Label {
                    anchors.centerIn: parent
                    visible: TimeMachine.diffItems.length === 0
                    color: Theme.textSecondary
                    text: TimeMachine.busy ? "Comparando…" : "Sin diferencias (o aún no se ha comparado)."
                }
            }
        }
    }

    // ---- confirmación de restauración ----
    Rectangle {
        id: confirm
        anchors.fill: parent
        visible: win.confirmEntry !== null
        color: "#66000000"

        MouseArea { anchors.fill: parent; onClicked: win.confirmEntry = null }

        Rectangle {
            anchors.centerIn: parent
            width: 460
            height: confirmCol.implicitHeight + 32
            radius: 14
            color: Theme.card

            Column {
                id: confirmCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                spacing: 12
                Label {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.bold: true
                    text: "Restaurar «" + (win.confirmEntry ? win.confirmEntry.name : "") + "»"
                }
                Label {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: Theme.textSecondary
                    text: "Desde la copia de " + TimeMachine.label(win.selSnap) + ". Se devolverá a su lugar original."
                }
                Row {
                    spacing: 8
                    GlassButton {
                        text: "Sin pisar lo existente"
                        enabled: !TimeMachine.busy
                        onClicked: { TimeMachine.restore(win.selSnap, win.confirmEntry.path, "", "keep"); win.confirmEntry = null; }
                    }
                    GlassButton {
                        text: "Sobrescribir (guarda lo actual)"
                        enabled: !TimeMachine.busy
                        onClicked: { TimeMachine.restore(win.selSnap, win.confirmEntry.path, "", "overwrite"); win.confirmEntry = null; }
                    }
                    GlassButton { text: "Cancelar"; onClicked: win.confirmEntry = null }
                }
                Label {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSize - 1
                    text: "«Sobrescribir» renombra lo que hay ahora a «nombre.pre-restore-FECHA» antes de reemplazarlo."
                }
            }
        }
    }
}
