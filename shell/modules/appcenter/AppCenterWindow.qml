import Quickshell
import QtQuick
import qs.components
import qs.services

// Centro de aplicaciones: descubrir (pacman, AUR y flatpak), instaladas y actualizaciones. Todo se confirma antes de ejecutarse.
FloatingWindow {
    id: win
    title: "Centro de aplicaciones"
    visible: AppCenter.open
    color: Theme.windowColor
    implicitWidth: 980
    implicitHeight: 660

    onVisibleChanged: {
        if (!visible) AppCenter.open = false;
        else if (!AppCenter.detected && !AppCenter.busy) AppCenter.detect();
    }

    property string tab: "discover"
    property var pendingInstall: null
    readonly property var tabs: [
        { id: "discover", title: "Descubrir" }, { id: "installed", title: "Instaladas" }, { id: "updates", title: "Actualizaciones" }
    ]
    readonly property var shown: tab === "discover" ? AppCenter.results : (tab === "installed" ? AppCenter.installed : AppCenter.updates)

    function sourceName(s) { return s === "aur" ? "AUR" : (s === "flatpak" ? "flatpak" : "pacman"); }

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    // ---- pestañas y búsqueda ----
    Row {
        id: tabRow
        x: 16; y: 14
        spacing: 6
        Repeater {
            model: win.tabs
            delegate: Rectangle {
                required property var modelData
                height: 28
                width: tl.implicitWidth + 24
                radius: 8
                color: win.tab === modelData.id ? Theme.accent : (th.hovered ? Theme.highlight : "transparent")
                Label { id: tl; anchors.centerIn: parent; text: modelData.title; color: win.tab === parent.modelData.id ? "white" : Theme.text }
                HoverHandler { id: th }
                TapHandler { onTapped: win.tab = modelData.id }
            }
        }
    }

    GlassField {
        id: search
        anchors { right: searchBtn.left; rightMargin: 8; top: tabRow.top }
        width: 300
        placeholder: "Buscar aplicaciones"
        onAccepted: { win.tab = "discover"; AppCenter.search(text); }
    }
    GlassButton {
        id: searchBtn
        anchors { right: parent.right; rightMargin: 16; verticalCenter: search.verticalCenter }
        text: "Buscar"
        enabled: !AppCenter.busy && AppCenter.detected
        onClicked: { win.tab = "discover"; AppCenter.search(search.text); }
    }

    Label {
        id: statusLine
        anchors { left: parent.left; right: parent.right; top: tabRow.bottom; margins: 16; topMargin: 10 }
        elide: Text.ElideRight
        color: Theme.textSecondary
        text: AppCenter.busy ? AppCenter.status : (AppCenter.status !== "" ? AppCenter.status : (AppCenter.detected ? "" : "Detectando gestores de paquetes…"))
    }

    GlassButton {
        anchors { right: parent.right; rightMargin: 16; top: statusLine.bottom; topMargin: 6 }
        visible: win.tab === "updates"
        text: "Actualizar todo (terminal)"
        enabled: !AppCenter.busy && AppCenter.updates.length > 0
        onClicked: AppCenter.upgradeRepos()
    }
    GlassButton {
        anchors { right: parent.right; rightMargin: 16; top: statusLine.bottom; topMargin: 6 }
        visible: win.tab === "installed"
        text: "Actualizar lista"
        enabled: !AppCenter.busy
        onClicked: AppCenter.refreshInstalled()
    }

    // ---- lista ----
    Rectangle {
        id: listBox
        anchors { left: parent.left; right: parent.right; top: statusLine.bottom; topMargin: 42; margins: 16; bottom: logBox.top; bottomMargin: 10 }
        radius: 10
        color: Theme.card
        clip: true

        Label {
            anchors { left: parent.left; top: parent.top; margins: 12 }
            visible: win.shown.length === 0
            color: Theme.textSecondary
            text: win.tab === "discover" ? "Escribe lo que buscas y pulsa Buscar."
                : (win.tab === "installed" ? "No hay aplicaciones instaladas que mostrar. Pulsa «Actualizar lista»." : "No hay actualizaciones conocidas. Pulsa la pestaña para comprobarlas.")
        }

        ListView {
            id: list
            anchors { fill: parent; margins: 6 }
            clip: true
            model: win.shown
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 52
                radius: 8
                color: index % 2 ? "transparent" : Theme.highlight

                Column {
                    anchors { left: parent.left; right: actions.left; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                    spacing: 2
                    Row {
                        spacing: 8
                        Label { text: modelData.name; font.bold: true; elide: Text.ElideRight }
                        Label { text: modelData.version; color: Theme.textSecondary }
                        Label { text: win.sourceName(modelData.source); color: Theme.accent }
                        Label {
                            visible: modelData.installed === true && win.tab === "discover"
                            text: "instalada"
                            color: Theme.textSecondary
                        }
                        Label {
                            visible: win.tab === "updates" && modelData.from
                            text: "desde " + modelData.from
                            color: Theme.textSecondary
                        }
                    }
                    Label {
                        width: parent.width
                        elide: Text.ElideRight
                        color: Theme.textSecondary
                        text: modelData.description || modelData.id
                        font.pixelSize: Theme.fontSize - 1
                    }
                }

                Row {
                    id: actions
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    GlassButton {
                        visible: win.tab === "discover" && modelData.installed !== true
                        text: "Instalar"
                        enabled: !AppCenter.busy
                        onClicked: win.pendingInstall = modelData
                    }
                    GlassButton {
                        visible: (win.tab === "discover" && modelData.installed === true) || win.tab === "installed"
                        text: "Desinstalar"
                        enabled: !AppCenter.busy
                        onClicked: AppCenter.previewRemove(modelData)
                    }
                    GlassButton {
                        visible: win.tab === "updates" && modelData.source === "flatpak"
                        text: "Actualizar"
                        enabled: !AppCenter.busy
                        onClicked: AppCenter.updateItem(modelData)
                    }
                }
            }
        }
    }

    // ---- registro en vivo ----
    Rectangle {
        id: logBox
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
        height: 130
        radius: 10
        color: Theme.card

        Label {
            id: logTitle
            anchors { left: parent.left; top: parent.top; margins: 10 }
            text: "Registro"
            font.bold: true
            color: Theme.textSecondary
        }
        ListView {
            anchors { left: parent.left; right: parent.right; top: logTitle.bottom; bottom: parent.bottom; margins: 10; topMargin: 4 }
            clip: true
            model: AppCenter.log
            onCountChanged: positionViewAtEnd()
            delegate: Label {
                required property string modelData
                width: ListView.view.width
                elide: Text.ElideRight
                font.family: "monospace"
                font.pixelSize: Theme.fontSize - 1
                color: modelData.indexOf("!") === 0 || modelData.indexOf("Código") === 0 ? "#ff9f0a" : Theme.textSecondary
                text: modelData
            }
        }
    }

    // ---- confirmar instalación ----
    Rectangle {
        anchors.fill: parent
        visible: win.pendingInstall !== null
        color: "#66000000"
        MouseArea { anchors.fill: parent; onClicked: win.pendingInstall = null }

        Rectangle {
            anchors.centerIn: parent
            width: 480
            height: installCol.implicitHeight + 32
            radius: 14
            color: Theme.card

            Column {
                id: installCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                spacing: 12
                Label {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.bold: true
                    text: win.pendingInstall ? "¿Instalar " + win.pendingInstall.name + " desde " + win.sourceName(win.pendingInstall.source) + "?" : ""
                }
                Label {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: Theme.textSecondary
                    text: win.pendingInstall && win.pendingInstall.source === "aur"
                        ? "Se compilará en una terminal kitty; el helper puede pedirte confirmaciones allí."
                        : (win.pendingInstall && win.pendingInstall.source === "pacman"
                            ? "Pedirá la contraseña con una ventana gráfica (pkexec)."
                            : "Se instala para tu usuario, sin privilegios de administrador.")
                }
                Row {
                    spacing: 8
                    GlassButton {
                        text: "Instalar"
                        onClicked: { AppCenter.install(win.pendingInstall); win.pendingInstall = null; }
                    }
                    GlassButton { text: "Cancelar"; onClicked: win.pendingInstall = null }
                }
            }
        }
    }

    // ---- confirmar desinstalación (con vista previa) ----
    Rectangle {
        anchors.fill: parent
        visible: AppCenter.pendingRemove !== null
        color: "#66000000"
        MouseArea { anchors.fill: parent; onClicked: AppCenter.cancelRemove() }

        Rectangle {
            anchors.centerIn: parent
            width: 480
            height: removeCol.implicitHeight + 32
            radius: 14
            color: Theme.card

            Column {
                id: removeCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                spacing: 10
                Label {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.bold: true
                    text: AppCenter.pendingRemove ? "Desinstalar " + AppCenter.pendingRemove.item.name : ""
                }
                Label {
                    width: parent.width
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                    text: "Esto es lo que quitaría pacman (incluye las dependencias que nada más necesita):"
                    visible: AppCenter.pendingRemove && AppCenter.pendingRemove.item.source !== "flatpak"
                }
                Rectangle {
                    width: parent.width
                    height: Math.min(220, previewList.contentHeight + 12)
                    radius: 8
                    color: Theme.highlight
                    ListView {
                        id: previewList
                        anchors { fill: parent; margins: 6 }
                        clip: true
                        model: AppCenter.pendingRemove ? AppCenter.pendingRemove.lines : []
                        delegate: Label { required property string modelData; width: ListView.view.width; elide: Text.ElideRight; text: modelData; font.family: "monospace" }
                    }
                }
                Row {
                    spacing: 8
                    GlassButton { text: "Desinstalar"; onClicked: AppCenter.confirmRemove() }
                    GlassButton { text: "Cancelar"; onClicked: AppCenter.cancelRemove() }
                }
            }
        }
    }
}
