.pragma library

// brightnessctl -m: dispositivo,clase,actual,porcentaje,máximo
function parseBacklight(text) {
    const f = text.trim().split("\n")[0].split(",");
    if (f.length < 5) return null;
    const pct = parseInt(f[3]);
    return isNaN(pct) ? null : { device: f[0], value: pct / 100 };
}

// ddcutil detect --brief: bloques "Display N" con "I2C bus: /dev/i2c-X". Ignora "Invalid display".
function parseDdcDetect(text) {
    const out = [];
    let cur = null;
    for (const line of text.split("\n")) {
        if (/^Display\s+\d+/.test(line)) cur = { buses: null, name: "" , bus: -1 }, out.push(cur);
        else if (/^\S/.test(line) && line.trim() !== "") cur = null;
        else if (cur) {
            let m = line.match(/I2C bus:\s+\/dev\/i2c-(\d+)/);
            if (m) cur.bus = parseInt(m[1]);
            m = line.match(/Model:\s+(.+)/);
            if (m) cur.name = m[1].trim();
        }
    }
    return out.filter(d => d.bus >= 0).map(d => ({ bus: d.bus, name: d.name }));
}

// ddcutil getvcp 10 --brief: "VCP 10 C 50 100" (actual y máximo)
function parseVcp(text) {
    const m = text.match(/VCP\s+10\s+C\s+(\d+)\s+(\d+)/);
    if (!m) return null;
    const max = parseInt(m[2]);
    return max > 0 ? parseInt(m[1]) / max : null;
}
