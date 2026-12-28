import Quickshell
import Quickshell.Io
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

    // El JavaScript de QML no sabe de zonas horarias: `date` da el desfase de cada ciudad.
    property var offsets: ({})          // minutos respecto a UTC
    Process {
        id: offsetProc
        command: ["sh", "-c", 'for z in "$@"; do TZ="$z" date +%z; done', "sh"].concat(win.zones)
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                text.trim().split("\n").forEach((line, i) => {
                    const m = line.match(/^([+-])(\d\d)(\d\d)$/);
                    if (m) out[win.zones[i]] = (m[1] === "-" ? -1 : 1) * (Number(m[2]) * 60 + Number(m[3]));
                });
                win.offsets = out;
            }
        }
    }
    // Se refresca cada minuto mientras la ventana está abierta (cambios de horario de verano).
    Timer { interval: 60000; running: win.visible; repeat: true; triggeredOnStart: true; onTriggered: offsetProc.running = true }

    // Temporizador y cronómetro miden con el reloj del sistema: contar ticks los atrasaba.
    property int timerLeft: 0           // segundos restantes
    property bool timerRunning: false
    property real endsAt: 0             // milisegundos desde 1970
    function toggleTimer() {
        if (timerRunning) {
            timerRunning = false;
        } else if (timerLeft > 0) {
            endsAt = Date.now() + timerLeft * 1000;
            timerRunning = true;
        }
    }
    Timer {
        interval: 200; repeat: true; running: win.timerRunning
        onTriggered: {
            win.timerLeft = Math.max(0, Math.ceil((win.endsAt - Date.now()) / 1000));
            if (win.timerLeft === 0) {
                win.timerRunning = false;
                Quickshell.execDetached(["notify-send", "-a", "Reloj", "-u", "critical", "Temporizador", "Se acabó el tiempo"]);
            }
        }
    }

    // Cronómetro
    property real elapsed: 0            // milisegundos
    property real startedAt: 0
    property bool swRunning: false
    function toggleStopwatch() {
        if (swRunning)
            elapsed = Date.now() - startedAt;
        else
            startedAt = Date.now() - elapsed;
        swRunning = !swRunning;
    }
    Timer {
        interval: 50; repeat: true; running: win.swRunning
        onTriggered: win.elapsed = Date.now() - win.startedAt
    }

    function fmt(sec) {
        const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = sec % 60;
        const p = n => (n < 10 ? "0" : "") + n;
        return (h > 0 ? h + ":" : "") + p(m) + ":" + p(s);
    }
    function cityTime(zone) {
        const offset = win.offsets[zone];
        if (offset === undefined) return "--:--";
        const d = new Date(win.now.getTime() + offset * 60000);
        const p = n => (n < 10 ? "0" : "") + n;
        return p(d.getUTCHours()) + ":" + p(d.getUTCMinutes());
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
                GlassButton { text: win.timerRunning ? "Pausar" : "Iniciar"; onClicked: win.toggleTimer() }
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
                GlassButton { text: win.swRunning ? "Pausar" : "Iniciar"; onClicked: win.toggleStopwatch() }
                GlassButton { text: "Reiniciar"; onClicked: { win.swRunning = false; win.elapsed = 0 } }
            }
        }
    }

    WindowRim {}
}
