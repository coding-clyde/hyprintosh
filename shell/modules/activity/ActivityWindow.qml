import Quickshell
import QtQuick
import qs.components
import qs.services

// Monitor de actividad: procesos, CPU por núcleo, memoria, GPU y sensores reales.
FloatingWindow {
    id: win
    title: "Monitor de actividad"
    visible: ActivityMonitor.open
    color: Theme.windowColor
    implicitWidth: 860
    implicitHeight: 652

    onVisibleChanged: if (!visible) ActivityMonitor.open = false

    property string tab: "procs"
    property int selPid: -1       // proceso seleccionado por PID: la lista se reordena cada pocos segundos

    // Al reordenarse la lista, la selección sigue al mismo proceso.
    Connections {
        target: ActivityMonitor
        function onSortedProcsChanged() {
            const i = ActivityMonitor.sortedProcs.findIndex(p => p.pid === win.selPid);
            if (i < 0) win.selPid = -1;   // el proceso ya no existe
            list.currentIndex = i;
        }
    }
    readonly property var tabs: [
        { id: "procs", title: "Procesos" }, { id: "cpu", title: "CPU" }, { id: "mem", title: "Memoria" },
        { id: "gpu", title: "GPU" }, { id: "sensors", title: "Sensores" }
    ]

    function pct(v) { return Math.round(v * 100) + " %"; }
    function gib(v) { return v.toFixed(1) + " GiB"; }

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    TitleBar { window: win }

    // Contenido, bajo la barra unificada.
    Item {
        anchors { fill: parent; topMargin: Theme.sidebarTop }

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

        // --- Procesos ---
        Item {
            visible: win.tab === "procs"
            anchors { left: parent.left; right: parent.right; top: tabRow.bottom; bottom: parent.bottom; margins: 16; topMargin: 12 }

            GlassField {
                id: search
                width: 260
                placeholder: "Buscar proceso o PID"
                onTextChanged: ActivityMonitor.filter = text
            }
            Row {
                anchors { right: parent.right; verticalCenter: search.verticalCenter }
                spacing: 8
                GlassButton { text: "Cerrar"; enabled: win.selPid > 1; onClicked: ActivityMonitor.kill(win.selPid, "TERM") }
                GlassButton { text: "Forzar cierre"; enabled: win.selPid > 1; onClicked: ActivityMonitor.kill(win.selPid, "KILL") }
            }
            Row {
                id: head
                anchors.top: search.bottom
                anchors.topMargin: 10
                height: 24
                Repeater {
                    model: [{ k: "name", t: "Proceso", w: 330 }, { k: "pid", t: "PID", w: 80 }, { k: "cpu", t: "% CPU", w: 90 }, { k: "mem", t: "% Mem", w: 90 }]
                    delegate: Label {
                        required property var modelData
                        width: modelData.w
                        text: modelData.t + (ActivityMonitor.sortBy === modelData.k ? " ▾" : "")
                        font.bold: true
                        color: Theme.textSecondary
                        TapHandler { onTapped: ActivityMonitor.sortBy = modelData.k }
                    }
                }
                Label { width: 90; text: "Memoria"; font.bold: true; color: Theme.textSecondary }
            }
            ListView {
                id: list
                anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom }
                clip: true
                model: ActivityMonitor.sortedProcs
                currentIndex: -1
                delegate: Rectangle {
                    required property int index
                    required property var modelData
                    width: ListView.view.width
                    height: 26
                    radius: 6
                    color: ListView.isCurrentItem ? Theme.accent : (index % 2 ? "transparent" : Theme.highlight)
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        Label { width: 330; leftPadding: 6; elide: Text.ElideRight; text: modelData.name; color: list.currentIndex === index ? "white" : Theme.text }
                        Label { width: 80; text: modelData.pid; color: list.currentIndex === index ? "white" : Theme.textSecondary }
                        Label { width: 90; text: modelData.cpu.toFixed(1); color: list.currentIndex === index ? "white" : Theme.text }
                        Label { width: 90; text: modelData.mem.toFixed(1); color: list.currentIndex === index ? "white" : Theme.text }
                        Label { width: 90; text: modelData.rssMiB.toFixed(0) + " MiB"; color: list.currentIndex === index ? "white" : Theme.text }
                    }
                    TapHandler { onTapped: { win.selPid = modelData.pid; list.currentIndex = index; } }
                }
            }
        }

        // --- CPU ---
        Flickable {
            visible: win.tab === "cpu"
            anchors { left: parent.left; right: parent.right; top: tabRow.bottom; bottom: parent.bottom; margins: 16; topMargin: 16 }
            contentHeight: cpuCol.height
            clip: true
            Column {
                id: cpuCol
                width: parent.width
                spacing: 8
                Label { text: "Carga media: " + ActivityMonitor.load.map(v => v.toFixed(2)).join("  ") }
                Repeater {
                    model: ActivityMonitor.cores
                    delegate: Row {
                        required property var modelData
                        spacing: 12
                        Label { width: 70; text: modelData.name === "cpu" ? "Total" : "Núcleo " + modelData.name.slice(3) }
                        Rectangle {
                            width: 520; height: 12; radius: 6; color: Theme.glassBorder
                            anchors.verticalCenter: parent.verticalCenter
                            Rectangle { width: Math.max(12, parent.width * modelData.value); height: parent.height; radius: 6; color: Theme.accent
                                Behavior on width { NumberAnimation { duration: 400 } } }
                        }
                        Label { text: win.pct(modelData.value) }
                    }
                }
            }
        }

        // --- Memoria ---
        Column {
            visible: win.tab === "mem"
            anchors { left: parent.left; right: parent.right; top: tabRow.bottom; margins: 16; topMargin: 16 }
            spacing: 12
            Label { text: "Memoria: " + win.gib(ActivityMonitor.mem.used) + " de " + win.gib(ActivityMonitor.mem.total) }
            Rectangle { width: 560; height: 14; radius: 7; color: Theme.glassBorder
                Rectangle { width: ActivityMonitor.mem.total > 0 ? parent.width * ActivityMonitor.mem.used / ActivityMonitor.mem.total : 0; height: parent.height; radius: 7; color: Theme.accent } }
            Label { text: "Caché y búferes: " + win.gib(ActivityMonitor.mem.cached); color: Theme.textSecondary }
            Label { text: "Swap: " + win.gib(ActivityMonitor.mem.swapUsed) + " de " + win.gib(ActivityMonitor.mem.swapTotal); color: Theme.textSecondary }
        }

        // --- GPU ---
        Column {
            visible: win.tab === "gpu"
            anchors { left: parent.left; right: parent.right; top: tabRow.bottom; margins: 16; topMargin: 16 }
            spacing: 14
            Label { visible: ActivityMonitor.gpus.length === 0; text: "No se detecta ninguna GPU con datos de uso (hace falta nvidia-smi o el controlador amdgpu)."; color: Theme.textSecondary }
            Repeater {
                model: ActivityMonitor.gpus
                delegate: Column {
                    required property var modelData
                    spacing: 6
                    Label { text: modelData.vendor + " · " + modelData.name; font.bold: true }
                    Label { text: "Uso: " + win.pct(modelData.util) }
                    Label { text: "VRAM: " + modelData.vramUsedMiB.toFixed(0) + " de " + modelData.vramTotalMiB.toFixed(0) + " MiB"; color: Theme.textSecondary }
                    Label { visible: !isNaN(modelData.celsius); text: "Temperatura: " + modelData.celsius.toFixed(0) + " °C"; color: Theme.textSecondary }
                }
            }
        }

        // --- Sensores ---
        Flickable {
            visible: win.tab === "sensors"
            anchors { left: parent.left; right: parent.right; top: tabRow.bottom; bottom: parent.bottom; margins: 16; topMargin: 16 }
            contentHeight: senCol.height
            clip: true
            Column {
                id: senCol
                width: parent.width
                spacing: 6
                Label { visible: ActivityMonitor.temps.length + ActivityMonitor.fans.length === 0; text: "Este equipo no expone sensores (es habitual en máquinas virtuales)."; color: Theme.textSecondary }
                Repeater {
                    model: ActivityMonitor.temps
                    delegate: Label { required property var modelData; text: modelData.chip + " · " + modelData.label + ": " + modelData.celsius.toFixed(1) + " °C" }
                }
                Repeater {
                    model: ActivityMonitor.fans
                    delegate: Label { required property var modelData; text: modelData.chip + " · " + modelData.label + ": " + modelData.rpm + " rpm" }
                }
            }
        }
    }

    WindowRim {}
}
