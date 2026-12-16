pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// CPU y memoria reales desde /proc, solo mientras haya un widget de sistema visible.
Singleton {
    id: root

    property bool active: false
    property real cpu: 0
    property real memUsed: 0
    property real memTotal: 0
    property var last: null

    Timer { interval: 2000; running: root.active; repeat: true; triggeredOnStart: true; onTriggered: stat.running = true }

    Process {
        id: stat
        command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable)' /proc/meminfo"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const f = lines[0].trim().split(/\s+/).slice(1).map(Number);
                const idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0);
                if (root.last) {
                    const dt = total - root.last.total, di = idle - root.last.idle;
                    root.cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0;
                }
                root.last = { idle: idle, total: total };
                let t = 0, a = 0;
                for (const l of lines.slice(1)) {
                    if (l.startsWith("MemTotal")) t = parseInt(l.split(/\s+/)[1]);
                    else if (l.startsWith("MemAvailable")) a = parseInt(l.split(/\s+/)[1]);
                }
                root.memTotal = t / 1048576;
                root.memUsed = (t - a) / 1048576;
            }
        }
    }
}
