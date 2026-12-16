.pragma library

// Recolector y analizador del Monitor de actividad (CPU por núcleo, memoria, procesos, GPU y sensores).
var SCRIPT = [
    "echo '##STAT'; grep '^cpu' /proc/stat",
    "echo '##MEM'; grep -E '^(MemTotal|MemAvailable|SwapTotal|SwapFree|Buffers|Cached):' /proc/meminfo",
    "echo '##LOAD'; cat /proc/loadavg",
    "echo '##PROCS'; ps -eo pid=,user=,comm=,pcpu=,pmem=,rss= --sort=-pcpu 2>/dev/null | head -n 60",
    "echo '##TEMPS'; for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name 2>/dev/null); for t in $h/temp*_input; do [ -f \"$t\" ] || continue; l=\"${t%_input}_label\"; lab=$(cat \"$l\" 2>/dev/null || basename \"${t%_input}\"); echo \"$n|$lab|$(cat \"$t\" 2>/dev/null)\"; done; done",
    "echo '##FANS'; for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name 2>/dev/null); for f in $h/fan*_input; do [ -f \"$f\" ] || continue; echo \"$n|$(basename \"${f%_input}\")|$(cat \"$f\" 2>/dev/null)\"; done; done",
    "echo '##GPU'; command -v nvidia-smi >/dev/null && nvidia-smi --query-gpu=name,utilization.gpu,memory.used,memory.total,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | sed 's/^/nvidia|/; s/, */|/g'; for d in /sys/class/drm/card*/device; do [ -f \"$d/gpu_busy_percent\" ] && echo \"amd|$(cat $d/gpu_busy_percent)|$(cat $d/mem_info_vram_used 2>/dev/null || echo 0)|$(cat $d/mem_info_vram_total 2>/dev/null || echo 0)\"; done; true"
].join("; ");

function sections(text) {
    const out = {};
    let cur = null;
    for (const line of text.split("\n")) {
        if (line.startsWith("##")) { cur = line.slice(2).trim(); out[cur] = []; }
        else if (cur !== null && line.trim() !== "") out[cur].push(line);
    }
    return out;
}

function parseStat(lines) {
    // [{ name, idle, total }] — "cpu" es el total y cpuN los núcleos
    return lines.map(l => {
        const f = l.trim().split(/\s+/);
        const v = f.slice(1).map(Number);
        return { name: f[0], idle: (v[3] || 0) + (v[4] || 0), total: v.reduce((a, b) => a + b, 0) };
    });
}

// Uso (0..1) por entrada entre dos lecturas.
function usage(prev, cur) {
    if (!prev) return cur.map(c => ({ name: c.name, value: 0 }));
    const byName = {};
    for (const p of prev) byName[p.name] = p;
    return cur.map(c => {
        const p = byName[c.name];
        const dt = p ? c.total - p.total : 0, di = p ? c.idle - p.idle : 0;
        return { name: c.name, value: dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0 };
    });
}

function parseMem(lines) {
    const m = {};
    for (const l of lines) {
        const p = l.split(/\s+/);
        m[p[0].replace(":", "")] = parseInt(p[1]) / 1048576;   // kB -> GiB
    }
    const used = (m.MemTotal || 0) - (m.MemAvailable || 0);
    return { total: m.MemTotal || 0, used: used, cached: (m.Cached || 0) + (m.Buffers || 0),
             swapTotal: m.SwapTotal || 0, swapUsed: (m.SwapTotal || 0) - (m.SwapFree || 0) };
}

function parseProcs(lines) {
    const out = [];
    for (const l of lines) {
        const t = l.trim().split(/\s+/);
        if (t.length < 6) continue;
        const rss = parseInt(t[t.length - 1]), pmem = parseFloat(t[t.length - 2]), pcpu = parseFloat(t[t.length - 3]);
        if (isNaN(rss) || isNaN(pmem) || isNaN(pcpu)) continue;
        out.push({ pid: parseInt(t[0]), user: t[1], name: t.slice(2, t.length - 3).join(" "), cpu: pcpu, mem: pmem, rssMiB: rss / 1024 });
    }
    return out;
}

function parseTemps(lines) {
    const out = [];
    for (const l of lines) {
        const p = l.split("|");
        const v = parseInt(p[2]);
        if (p.length < 3 || isNaN(v)) continue;
        out.push({ chip: p[0], label: p[1], celsius: v / 1000 });
    }
    return out;
}

function parseFans(lines) {
    const out = [];
    for (const l of lines) {
        const p = l.split("|"), v = parseInt(p[2]);
        if (p.length < 3 || isNaN(v)) continue;
        out.push({ chip: p[0], label: p[1], rpm: v });
    }
    return out;
}

function parseGpu(lines) {
    const out = [];
    for (const l of lines) {
        const p = l.split("|");
        if (p[0] === "nvidia" && p.length >= 6)
            out.push({ vendor: "NVIDIA", name: p[1], util: parseFloat(p[2]) / 100, vramUsedMiB: parseFloat(p[3]), vramTotalMiB: parseFloat(p[4]), celsius: parseFloat(p[5]) });
        else if (p[0] === "amd" && p.length >= 4)
            out.push({ vendor: "AMD", name: "GPU AMD", util: parseFloat(p[1]) / 100, vramUsedMiB: parseFloat(p[2]) / 1048576, vramTotalMiB: parseFloat(p[3]) / 1048576, celsius: NaN });
    }
    return out;
}

function parse(text) {
    const s = sections(text);
    return {
        stat: parseStat(s.STAT || []),
        mem: parseMem(s.MEM || []),
        load: (s.LOAD && s.LOAD[0]) ? s.LOAD[0].split(/\s+/).slice(0, 3).map(parseFloat) : [0, 0, 0],
        procs: parseProcs(s.PROCS || []),
        temps: parseTemps(s.TEMPS || []),
        fans: parseFans(s.FANS || []),
        gpus: parseGpu(s.GPU || [])
    };
}
