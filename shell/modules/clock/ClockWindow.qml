import Quickshell
import QtQuick
import qs.components
import qs.services

// Reloj: hora en varias ciudades, temporizador y cronómetro.
FloatingWindow {
    id: win
    title: "Reloj"
    visible: AppWindows.clockOpen
    color: Theme.windowColor
    implicitWidth: 460
    implicitHeight: 532
    onVisibleChanged: if (!visible) AppWindows.clockOpen = false

    property int tab: 0                  // 0 mundial, 1 temporizador, 2 cronómetro
    property var zones: ["Europe/Madrid", "America/New_York", "America/Los_Angeles", "Asia/Tokyo", "Australia/Sydney"]
    property date now: new Date()

    Timer { interval: 1000; running: win.visible; repeat: true; onTriggered: win.now = new Date() }

    // Temporizador
    property int timerLeft: 0           // segundos restantes
    property bool timerRunning: false
    Timer {
        interval: 1000; repeat: true; running: win.timerRunning
        onTriggered: { win.timerLeft = Math.max(0, win.timerLeft - 1); if (win.timerLeft === 0) win.timerRunning = false; }
    }

    // Cronómetro
    property real elapsed: 0            // milisegundos
    property real startedAt: 0
    property bool swRunning: false
    Timer {
        interval: 50; repeat: true; running: win.swRunning
        onTriggered: win.elapsed = win.elapsed + 50
    }

    function fmt(sec) {
        const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = sec % 60;
        const p = n => (n < 10 ? "0" : "") + n;
        return (h > 0 ? h + ":" : "") + p(m) + ":" + p(s);
    }
    function cityTime(zone) {
        return win.now.toLocaleTimeString("es-ES", { timeZone: zone, hour: "2-digit", minute: "2-digit" });
    }
    function cityName(zone) { return zone.split("/").pop().replace(/_/g, " ") }

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    TitleBar { window: win }

    // Contenido, bajo la barra unificada.
    Item {
        anchors { fill: parent; topMargin: Theme.sidebarTop }

        Row {
            id: tabs
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 16 }
            spacing: 6
            Choice {
                model: [{ value: 0, text: "Mundial" }, { value: 1, text: "Temporizador" }, { value: 2, text: "Cronómetro" }]
                current: win.tab
                onPicked: v => win.tab = v
            }
        }

        // --- mundial ---
        ListView {
            visible: win.tab === 0
            anchors { top: tabs.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 16 }
            model: win.zones
            spacing: 6
            delegate: Rectangle {
                required property string modelData
                width: ListView.view.width
                height: 56
                radius: 10
                color: Theme.card
                Label { anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter } text: win.cityName(modelData); font.pixelSize: 15 }
                Label { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: win.cityTime(modelData); font.pixelSize: 24; font.bold: true }
            }
        }

        // --- temporizador ---
        Column {
            visible: win.tab === 1
            anchors.centerIn: parent
            spacing: 16
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: win.fmt(win.timerLeft); font.pixelSize: 56; font.bold: true }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Repeater {
                    model: [1, 5, 10, 25, 60]
                    delegate: GlassButton {
                        required property int modelData
                        text: modelData + " min"
                        onClicked: { win.timerLeft = modelData * 60; win.timerRunning = false }
                    }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                GlassButton { text: win.timerRunning ? "Pausar" : "Iniciar"; onClicked: { if (win.timerLeft > 0) win.timerRunning = !win.timerRunning } }
                GlassButton { text: "Borrar"; onClicked: { win.timerRunning = false; win.timerLeft = 0 } }
            }
        }

        // --- cronómetro ---
        Column {
            visible: win.tab === 2
            anchors.centerIn: parent
            spacing: 16
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: win.fmt(Math.floor(win.elapsed / 1000)) + "." + String(Math.floor(win.elapsed % 1000 / 100)); font.pixelSize: 56; font.bold: true }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                GlassButton { text: win.swRunning ? "Pausar" : "Iniciar"; onClicked: win.swRunning = !win.swRunning }
                GlassButton { text: "Reiniciar"; onClicked: { win.swRunning = false; win.elapsed = 0 } }
            }
        }
    }

    WindowRim {}
}
