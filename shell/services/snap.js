.pragma library

// Geometría del Snap avanzado. Todo en píxeles lógicos del monitor.
// monitor: { x, y, width, height, scale, reserved: [izq, arriba, der, abajo] } (como `hyprctl -j monitors`).

function usable(mon, gap) {
    const s = mon.scale || 1;
    const r = mon.reserved || [0, 0, 0, 0];
    return {
        x: mon.x + r[0] + gap,
        y: mon.y + r[1] + gap,
        w: mon.width / s - r[0] - r[2] - gap * 2,
        h: mon.height / s - r[1] - r[3] - gap * 2
    };
}

// Celda de una cuadrícula cols x rows; c, r empiezan en 0; sc, sr = casillas que ocupa.
function cell(mon, cols, rows, c, r, sc, sr, gap) {
    const g = gap === undefined ? 8 : gap;
    const u = usable(mon, g);
    const cw = (u.w - g * (cols - 1)) / cols;
    const ch = (u.h - g * (rows - 1)) / rows;
    sc = sc || 1; sr = sr || 1;
    const x0 = u.x + c * (cw + g), y0 = u.y + r * (ch + g);
    const x1 = x0 + cw * sc + g * (sc - 1), y1 = y0 + ch * sr + g * (sr - 1);
    // Se redondean los bordes (no el ancho) para que la última casilla llegue exacta al borde útil.
    return { x: Math.round(x0), y: Math.round(y0), w: Math.round(x1) - Math.round(x0), h: Math.round(y1) - Math.round(y0) };
}

const NAMES = {
    "left":          [2, 1, 0, 0, 1, 1],
    "right":         [2, 1, 1, 0, 1, 1],
    "top":           [1, 2, 0, 0, 1, 1],
    "bottom":        [1, 2, 0, 1, 1, 1],
    "top-left":      [2, 2, 0, 0, 1, 1],
    "top-right":     [2, 2, 1, 0, 1, 1],
    "bottom-left":   [2, 2, 0, 1, 1, 1],
    "bottom-right":  [2, 2, 1, 1, 1, 1],
    "third-left":    [3, 1, 0, 0, 1, 1],
    "third-center":  [3, 1, 1, 0, 1, 1],
    "third-right":   [3, 1, 2, 0, 1, 1],
    "twothirds-left":  [3, 1, 0, 0, 2, 1],
    "twothirds-right": [3, 1, 1, 0, 2, 1],
    "maximize":      [1, 1, 0, 0, 1, 1]
};

// name: uno de NAMES, "center" (60 % centrado) o "grid:COLSxROWS:C,R[:SC,SR]".
function rect(mon, name, gap) {
    if (name === "center") {
        const u = usable(mon, gap === undefined ? 8 : gap);
        const w = Math.round(u.w * 0.6), h = Math.round(u.h * 0.7);
        return { x: Math.round(u.x + (u.w - w) / 2), y: Math.round(u.y + (u.h - h) / 2), w: w, h: h };
    }
    if (name.startsWith("grid:")) {
        const p = name.split(":");
        if (p.length < 3 || p.length > 4) return null;
        const cr = p[1].split("x").map(Number), pos = p[2].split(",").map(Number);
        const span = p[3] ? p[3].split(",").map(Number) : [1, 1];
        if (cr.length !== 2 || pos.length !== 2 || cr.some(isNaN) || pos.some(isNaN) || span.some(isNaN)) return null;
        if (cr[0] < 1 || cr[1] < 1 || pos[0] < 0 || pos[1] < 0 || pos[0] + span[0] > cr[0] || pos[1] + span[1] > cr[1]) return null;
        return cell(mon, cr[0], cr[1], pos[0], pos[1], span[0], span[1], gap);
    }
    const n = NAMES[name];
    return n ? cell(mon, n[0], n[1], n[2], n[3], n[4], n[5], gap) : null;
}

// Monitor que contiene el centro de la ventana (win: {at:[x,y], size:[w,h]}); si ninguno, el primero.
function monitorOf(monitors, win) {
    const cx = win.at[0] + win.size[0] / 2, cy = win.at[1] + win.size[1] / 2;
    for (const m of monitors) {
        const s = m.scale || 1;
        if (cx >= m.x && cx < m.x + m.width / s && cy >= m.y && cy < m.y + m.height / s) return m;
    }
    return monitors[0];
}

// Siguiente ciclo al repetir el mismo atajo: mitad -> dos tercios -> tercio.
function cycle(current, name) {
    const order = {
        "left": ["left", "twothirds-left", "third-left"],
        "right": ["right", "twothirds-right", "third-right"]
    };
    const seq = order[name];
    if (!seq) return name;
    const i = seq.indexOf(current);
    return i < 0 ? seq[0] : seq[(i + 1) % seq.length];
}
