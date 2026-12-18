import QtQuick
import qs.components
import qs.services

// CPU y memoria con gráfico de los últimos minutos. Muestrea SysStats cada 2 s.
Column {
    id: root
    property var instance: null
    width: parent ? parent.width : 200
    spacing: 6

    property var cpuHist: []
    property var memHist: []

    Component.onCompleted: SysStats.active = true

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.cpuHist = root.cpuHist.concat([SysStats.cpu]).slice(-60);
            const m = SysStats.memTotal > 0 ? SysStats.memUsed / SysStats.memTotal : 0;
            root.memHist = root.memHist.concat([m]).slice(-60);
            canvas.requestPaint();
        }
    }

    Label { text: "CPU " + Math.round(SysStats.cpu * 100) + " %   Memoria " + SysStats.memUsed.toFixed(1) + " / " + SysStats.memTotal.toFixed(1) + " GiB"; font.pixelSize: 12 }

    Canvas {
        id: canvas
        width: parent.width
        height: 90
        onPaint: {
            const c = getContext("2d");
            c.reset();
            c.fillStyle = Qt.rgba(1, 1, 1, 0.06);
            c.fillRect(0, 0, width, height);
            const plot = (arr, color) => {
                if (arr.length < 2) return;
                c.beginPath();
                c.strokeStyle = color;
                c.lineWidth = 2;
                for (let i = 0; i < arr.length; i++) {
                    const x = width * (i / 59);
                    const y = height - 4 - Math.max(0, Math.min(1, arr[i])) * (height - 8);
                    if (i === 0) c.moveTo(x, y); else c.lineTo(x, y);
                }
                c.stroke();
            };
            plot(root.memHist, "#8fbf6a");
            plot(root.cpuHist, Theme.accent);
        }
    }

    Row {
        spacing: 12
        Label { text: "● CPU"; color: Theme.accent; font.pixelSize: 11 }
        Label { text: "● Memoria"; color: "#8fbf6a"; font.pixelSize: 11 }
    }
}
