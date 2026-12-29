pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "sysmon.js" as M

// Monitor de actividad: lee /proc, ps, /sys/class/hwmon y nvidia-smi/amdgpu cada 2 s, solo mientras la ventana está abierta.
Singleton {
    id: root

    property bool open: false
    property var cores: []       // [{ name, value }] (primero "cpu" total)
    property var mem: ({ total: 0, used: 0, cached: 0, swapTotal: 0, swapUsed: 0 })
    property var load: [0, 0, 0]
    property var procs: []
    property var temps: []
    property var fans: []
    property var gpus: []
    property var prevStat: null
    property string sortBy: "cpu"   // cpu | mem | name | pid
    property string filter: ""
    property string notice: ""

    readonly property var sortedProcs: {
        const q = filter.trim().toLowerCase();
        const l = procs.filter(p => q === "" || p.name.toLowerCase().includes(q) || String(p.pid) === q);
        if (sortBy === "mem") l.sort((a, b) => b.mem - a.mem);
        else if (sortBy === "name") l.sort((a, b) => a.name.localeCompare(b.name));
        else if (sortBy === "pid") l.sort((a, b) => a.pid - b.pid);
        else l.sort((a, b) => b.cpu - a.cpu);
        return l;
    }

    function show() { open = true; Windows.present("Monitor de actividad"); }
    // Minimizada no se cierra: se trae al frente.
    function toggle() {
        if (open && Windows.shellWindow("Monitor de actividad")?.hidden) show();
        else open = !open;
    }

    // signal: "TERM" (cerrar) o "KILL" (forzar). Solo procesos del propio usuario: el sistema no deja más.
    function kill(pid, signal) {
        if (!(pid > 1)) return;
        Quickshell.execDetached(["kill", "-" + (signal === "KILL" ? "KILL" : "TERM"), String(pid)]);
        root.notice = (signal === "KILL" ? "Forzado el cierre de " : "Cerrando ") + pid;
        refresh.restart();
    }

    Timer { id: refresh; interval: 400; onTriggered: collect.running = true }
    Timer { interval: 2000; running: root.open; repeat: true; triggeredOnStart: true; onTriggered: if (!collect.running) collect.running = true }

    Process {
        id: collect
        command: ["sh", "-c", M.SCRIPT]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = M.parse(text);
                root.cores = M.usage(root.prevStat, d.stat);
                root.prevStat = d.stat;
                root.mem = d.mem;
                root.load = d.load;
                root.procs = d.procs;
                root.temps = d.temps;
                root.fans = d.fans;
                root.gpus = d.gpus;
            }
        }
    }
}
