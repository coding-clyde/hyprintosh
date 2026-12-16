pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "snap.js" as S

// Snap avanzado: mitades, tercios, cuartos, cuadrículas y centrado de la ventana activa.
// La geometría (snap.js) está probada con node. El envío a Hyprland usa la API Lua de 0.55+, cuya firma
// exacta de mover/redimensionar en píxeles no está verificada: se prueban variantes y se recuerda la que responde "ok".
Singleton {
    id: root

    property int gap: 8
    property string lastName: ""
    property string lastAddr: ""
    property string status: ""

    // Variantes candidatas; {A} dirección, {X},{Y},{W},{H} valores.
    readonly property var moveVariants: [
        'hl.dsp.window.move({ x = {X}, y = {Y}, exact = true, window = "address:{A}" })',
        'hl.dsp.window.move({ x = {X}, y = {Y}, absolute = true, window = "address:{A}" })'
    ]
    readonly property var resizeVariants: [
        'hl.dsp.window.resize({ x = {W}, y = {H}, exact = true, window = "address:{A}" })',
        'hl.dsp.window.resize({ x = {W}, y = {H}, absolute = true, window = "address:{A}" })'
    ]
    property int moveIdx: 0
    property int resizeIdx: 0

    property var pending: null
    property var queue: []

    function snap(name) {
        if (name === "") return;
        if (query.running) return;
        root.pending = name;
        query.running = true;
    }

    function fill(tpl, a, r) {
        return tpl.replace(/\{A\}/g, a).replace("{X}", r.x).replace("{Y}", r.y).replace("{W}", r.w).replace("{H}", r.h);
    }

    function run(expr, done) {
        exec.done = done;
        exec.command = ["hyprctl", "dispatch", expr];
        exec.running = true;
    }

    // Pasos: flotar si hace falta, mover, redimensionar; cada paso prueba variantes hasta que una responde "ok".
    function apply(win, rect) {
        const steps = [];
        const a = win.address.replace(/^0x/, "0x");
        if (!win.floating)
            steps.push({ variants: ['hl.dsp.window.float({ action = "toggle", window = "address:' + a + '" })'], key: null });
        steps.push({ variants: root.resizeVariants.map(t => fill(t, a, rect)), key: "resizeIdx" });
        steps.push({ variants: root.moveVariants.map(t => fill(t, a, rect)), key: "moveIdx" });
        runStep(steps, 0, 0);
    }

    function runStep(steps, i, v) {
        if (i >= steps.length) { root.status = "ok"; return; }
        const st = steps[i];
        const start = st.key && v === 0 ? root[st.key] : v;
        if (start >= st.variants.length) { root.status = "La API de Hyprland no aceptó ninguna variante de " + (st.key || "float"); console.warn("[hyprintosh] snap:", root.status); return; }
        run(st.variants[start], out => {
            if (out.trim() === "ok") {
                if (st.key) root[st.key] = start;
                runStep(steps, i + 1, 0);
            } else {
                runStep(steps, i, start + 1);
            }
        });
    }

    Process {
        id: exec
        property var done: null
        stdout: StdioCollector {
            onStreamFinished: if (exec.done) exec.done(text)
        }
    }

    Process {
        id: query
        command: ["sh", "-c", "hyprctl -j activewindow; echo '@@@'; hyprctl -j monitors"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parts = text.split("@@@");
                    const win = JSON.parse(parts[0]);
                    const mons = JSON.parse(parts[1]);
                    if (!win || !win.address) return;
                    let name = root.pending;
                    if (name === "left" || name === "right")
                        name = win.address === root.lastAddr ? S.cycle(root.lastName, name) : name;
                    const rect = S.rect(S.monitorOf(mons, win), name, root.gap);
                    if (!rect) { root.status = "Posición desconocida: " + name; return; }
                    root.lastName = name;
                    root.lastAddr = win.address;
                    root.apply(win, rect);
                } catch (e) {
                    console.warn("[hyprintosh] snap: respuesta no válida de hyprctl:", e);
                }
            }
        }
    }
}
