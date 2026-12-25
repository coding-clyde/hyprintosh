.pragma library

// Traduce los dispatchers clásicos de Hyprland (hyprlang) a expresiones Lua (hl.dsp.*),
// que son las únicas que acepta `hyprctl dispatch` con configuración Lua (Hyprland >= 0.55).
// Devuelve null si no conoce el dispatcher.
function q(s) { return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"'; }

function translate(cmd) {
    const sp = cmd.indexOf(" ");
    const verb = sp < 0 ? cmd : cmd.slice(0, sp);
    const arg = sp < 0 ? "" : cmd.slice(sp + 1).trim();

    // "ws,address:0x.." → [ws, window?]
    const parts = arg.split(",").map(x => x.trim());
    const win = parts.find(p => p.startsWith("address:"));
    const winOpt = win ? ", window = " + q(win) : "";

    switch (verb) {
    case "killactive": return "hl.dsp.window.close()";
    case "closewindow": return win ? "hl.dsp.window.close({ window = " + q(arg) + " })" : "hl.dsp.window.close()";
    case "fullscreen": return arg === "1" ? "hl.dsp.window.fullscreen({ mode = 1 })" : "hl.dsp.window.fullscreen()";
    case "togglefloating": return "hl.dsp.window.float({ action = \"toggle\" })";
    case "layoutmsg": return "hl.dsp.layout(" + q(arg) + ")";
    case "workspace": return "hl.dsp.focus({ workspace = " + q(arg) + " })";
    case "focuswindow": return "hl.dsp.focus({ window = " + q(arg) + " })";
    case "movetoworkspacesilent": return "hl.dsp.window.move({ workspace = " + q(parts[0]) + ", follow = false" + winOpt + " })";
    case "movetoworkspace": return "hl.dsp.window.move({ workspace = " + q(parts[0]) + ", follow = true" + winOpt + " })";
    case "exit": return "hl.dsp.exit()";
    case "exec": return "hl.dsp.exec_cmd(" + q(arg) + ")";
    case "sendshortcut": {
        const p = arg.split(",").map(x => x.trim());
        if (p.length < 2) return null;
        // Sin ventana destino las teclas van a quien tenga el teclado, que puede ser el propio menú.
        const target = p[2] ? ", window = " + q(p[2]) : "";
        return "hl.dsp.send_shortcut({ mods = " + q(p[0]) + ", key = " + q(p[1]) + target + " })";
    }
    default: return null;
    }
}
