import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Fuentes instaladas (fc-list): lista con vista previa, al estilo Font Book.
FloatingWindow {
    id: win
    title: "Fuentes"
    visible: AppWindows.fontsOpen
    color: Theme.windowColor
    implicitWidth: 620
    implicitHeight: 520
    onVisibleChanged: if (!visible) AppWindows.fontsOpen = false

    property var families: []
    property string query: ""
    property string selected: ""

    Process {
        id: scan
        command: ["sh", "-c", "fc-list : family | cut -d, -f1 | sort -u"]
        running: win.visible
        stdout: StdioCollector {
            onStreamFinished: {
                win.families = text.split("\n").filter(l => l.trim() !== "");
                if (win.selected === "" && win.families.length > 0) win.selected = win.families[0];
            }
        }
    }

    readonly property var shown: families.filter(f => f.toLowerCase().includes(query.trim().toLowerCase()))

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    Rectangle {
        id: side
        width: 240
        height: parent.height
        color: Theme.sidebarColor
        SidebarLights { window: win }
        Column {
            anchors { fill: parent; margins: 10; topMargin: Theme.sidebarTop }
            spacing: 8
            GlassField { width: parent.width; placeholder: "Buscar fuente"; onTextChanged: win.query = text }
            ListView {
                width: parent.width
                height: parent.height - 40
                clip: true
                model: win.shown
                delegate: Item {
                    required property string modelData
                    width: ListView.view.width
                    height: 30
                    Rectangle { anchors.fill: parent; radius: 6; color: win.selected === modelData ? Theme.accent : "transparent" }
                    Label { anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter; right: parent.right }
                        elide: Text.ElideRight; text: modelData; color: win.selected === modelData ? "white" : Theme.text }
                    TapHandler { onTapped: win.selected = modelData }
                }
            }
        }
    }

    Flickable {
        anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 20 }
        contentHeight: preview.implicitHeight
        clip: true
        Column {
            id: preview
            width: parent.width
            spacing: 14
            Label { width: parent.width; text: win.selected; font.pixelSize: 18; font.bold: true }
            Text { width: parent.width; wrapMode: Text.Wrap; color: Theme.text; font.family: win.selected; font.pixelSize: 36; text: "Almacén de cajas de whisky" }
            Text { width: parent.width; wrapMode: Text.Wrap; color: Theme.text; font.family: win.selected; font.pixelSize: 18; text: "ABCDEFGHIJKLMNÑOPQRSTUVWXYZ\nabcdefghijklmnñopqrstuvwxyz\n0123456789 ¿?¡! €$%&@" }
        }
    }

    WindowRim {}
}
