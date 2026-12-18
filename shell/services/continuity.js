.pragma library

// Lógica pura de Share, Handoff y Portapapeles universal (sin Quickshell, para probarla con node).

function norm(s) {
    return String(s === undefined || s === null ? "" : s).normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
}

// ───────────────────────── Share ─────────────────────────

// KDE Connect usa ids hexadecimales con guiones bajos; se valida porque va como argumento a kdeconnect-cli.
function validDeviceId(id) { return typeof id === "string" && /^[A-Za-z0-9_]{4,64}$/.test(id); }

function decodeFileUri(u) {
    const m = /^file:\/\/([^\/]*)(\/.*)$/.exec(u.trim());
    if (!m || (m[1] !== "" && m[1] !== "localhost")) return null;
    try { return decodeURIComponent(m[2]); } catch (e) { return null; }
}

// text/uri-list (drag & drop) o líneas con rutas absolutas. Ignora comentarios (#) y duplicados.
function parseUriList(text) {
    const out = [], seen = {};
    for (const raw of String(text || "").split(/\r?\n/)) {
        const line = raw.trim();
        if (line === "" || line.startsWith("#")) continue;
        const p = line.startsWith("file://") ? decodeFileUri(line) : (line.startsWith("/") ? line : null);
        if (p && validSharePath(p) && !seen[p]) { seen[p] = true; out.push(p); }
    }
    return out;
}

function validSharePath(p) {
    return typeof p === "string" && p.startsWith("/") && p !== "/" && p.indexOf("\0") < 0 && p.indexOf("\n") < 0;
}

// Una orden por archivo: kdeconnect-cli -d ID --share=RUTA (forma con "=" para que ningún valor se confunda con una opción).
function shareCommands(deviceId, paths, cli) {
    const bin = cli || "kdeconnect-cli";
    const cmds = [], rejected = [];
    if (!validDeviceId(deviceId)) return { cmds: [], rejected: (paths || []).map(p => ({ path: p, reason: "dispositivo no válido" })) };
    for (const p of paths || []) {
        if (!validSharePath(p)) { rejected.push({ path: p, reason: "ruta no válida" }); continue; }
        cmds.push({ path: p, argv: [bin, "-d", deviceId, "--share=" + p] });
    }
    return { cmds: cmds, rejected: rejected };
}

function shareUrlCommand(deviceId, url, cli) {
    if (!validDeviceId(deviceId) || !isUrl(url)) return null;
    return [cli || "kdeconnect-cli", "-d", deviceId, "--share=" + url.trim()];
}

function shareTextCommand(deviceId, text, cli) {
    if (!validDeviceId(deviceId) || typeof text !== "string" || text === "") return null;
    return [cli || "kdeconnect-cli", "-d", deviceId, "--share-text=" + text];
}

function isUrl(text) { return /^https?:\/\/[^\s]+$/i.test(String(text || "").trim()); }

function classifyText(text) {
    const t = String(text || "").trim();
    if (t === "") return "empty";
    if (isUrl(t)) return "url";
    return "text";
}

function deviceStatus(d) {
    if (!d.paired) return { key: "unpaired", text: "Sin emparejar", canSend: false };
    if (!d.reachable) return { key: "offline", text: "Sin conexión", canSend: false };
    return { key: "ready", text: "Listo para recibir", canSend: true };
}

function sendableDevices(devices) { return (devices || []).filter(d => deviceStatus(d).canSend); }

function humanSize(n) {
    if (!(n >= 0)) return "";
    const u = ["B", "KiB", "MiB", "GiB", "TiB"];
    let i = 0;
    while (n >= 1024 && i < u.length - 1) { n /= 1024; i++; }
    return (i === 0 ? n : n.toFixed(n < 10 ? 1 : 0)) + " " + u[i];
}

// Historial: más reciente primero, tope de longitud, ids únicos.
function addHistory(list, entry, max) {
    const lim = max || 50;
    const e = Object.assign({ ts: Date.now() }, entry);
    return [e].concat((list || []).filter(x => !(x.ts === e.ts && x.name === e.name && x.dir === e.dir))).slice(0, lim);
}

// Detección de archivos recibidos observando una carpeta. state = { primed, known:{nombre:mtime}, pending:{nombre:{size,mtime}} }
// Un archivo se da por recibido cuando aparece (o cambia) y su tamaño es el mismo en dos lecturas seguidas.
function ignoredName(n) {
    return n.startsWith(".") || /\.(part|crdownload|tmp|kdeconnect|download)$/i.test(n) || n.endsWith("~");
}

function scanReceived(state, listing) {
    const st = state && state.primed ? state : { primed: false, known: {}, pending: {} };
    const next = { primed: true, known: Object.assign({}, st.known), pending: {} };
    const ready = [];
    for (const f of listing || []) {
        if (ignoredName(f.name)) continue;
        if (!st.primed) { next.known[f.name] = f.mtime; continue; }
        if (st.known[f.name] === f.mtime) continue;
        const prev = st.pending[f.name];
        if (prev && prev.size === f.size && prev.mtime === f.mtime) { next.known[f.name] = f.mtime; ready.push(f); }
        else next.pending[f.name] = { size: f.size, mtime: f.mtime };
    }
    const names = {};
    for (const f of listing || []) names[f.name] = true;
    for (const k of Object.keys(next.known)) if (!names[k]) delete next.known[k];
    return { state: next, ready: ready };
}

// Salida de `find DIR -maxdepth 1 -type f -printf '%f\t%s\t%T@\n'`
function parseListing(text) {
    const out = [];
    for (const l of String(text || "").split("\n")) {
        const p = l.split("\t");
        if (p.length < 3) continue;
        const size = parseInt(p[1]), mtime = parseFloat(p[2]);
        if (p[0] !== "" && !isNaN(size) && !isNaN(mtime)) out.push({ name: p[0], size: size, mtime: mtime });
    }
    return out;
}

// ───────────────────────── Handoff ─────────────────────────

function kindFromWindow(title, cls) {
    const t = String(title || ""), c = String(cls || "").toLowerCase();
    if (t === "Finder") return "finder";
    if (t === "Notas") return "notes";
    if (t === "Visor") return "pdf";
    if (t === "Galería" || t === "Galeria") return "gallery";
    if (/^(firefox|librewolf|zen|chromium|google-chrome|brave-browser|vivaldi|microsoft-edge|org\.mozilla\.firefox)/.test(c)) return "browser";
    return "other";
}

const KIND_LABEL = { finder: "Finder", notes: "Notas", pdf: "Visor de PDF", gallery: "Galería", browser: "Navegador", other: "Portapapeles" };

// ctx: { title, cls, finder:{path, selection:[]}, gallery:{file}, pdf:{file}, notes:{file}, clipboard:"" }
// Devuelve { kind, label, items:[{type:"file"|"folder"|"url"|"text", value, label}], hint }
function handoffPlan(ctx) {
    const c = ctx || {};
    const kind = kindFromWindow(c.title, c.cls);
    const clip = classifyText(c.clipboard);
    const fromClip = () => clip === "url" ? [{ type: "url", value: String(c.clipboard).trim(), label: String(c.clipboard).trim() }]
        : clip === "text" ? [{ type: "text", value: String(c.clipboard), label: String(c.clipboard).slice(0, 80) }] : [];
    const base = name => String(name).split("/").pop();
    let items = [], hint = "", origin = kind;

    if (kind === "finder") {
        const sel = (c.finder && c.finder.selection || []).filter(validSharePath);
        if (sel.length > 0) items = sel.map(p => ({ type: "file", value: p, label: base(p) }));
        else if (c.finder && validSharePath(c.finder.path)) items = [{ type: "folder", value: c.finder.path, label: base(c.finder.path) + "/" }];
    } else if (kind === "notes" && c.notes && validSharePath(c.notes.file)) {
        items = [{ type: "file", value: c.notes.file, label: base(c.notes.file) }];
    } else if (kind === "pdf" && c.pdf && validSharePath(c.pdf.file)) {
        items = [{ type: "file", value: c.pdf.file, label: base(c.pdf.file) }];
    } else if (kind === "gallery" && c.gallery && validSharePath(c.gallery.file)) {
        items = [{ type: "file", value: c.gallery.file, label: base(c.gallery.file) }];
    } else if (kind === "browser") {
        items = clip === "url" ? fromClip() : [];
        if (items.length === 0) hint = "Copia la dirección de la página (Ctrl+L, Ctrl+C) y vuelve a intentarlo.";
    }
    if (items.length === 0 && kind !== "browser") { items = fromClip(); origin = "other"; }
    if (items.length === 0 && hint === "") hint = "No hay nada que continuar: abre un archivo o copia un enlace o texto.";
    return { kind: items.length === 0 ? "none" : origin, source: kind, label: KIND_LABEL[items.length === 0 ? kind : origin] || "Portapapeles", items: items, hint: hint };
}

// ───────────────────────── Portapapeles ─────────────────────────

function clipType(preview) {
    const p = String(preview || "");
    if (/^\[\[ binary data /.test(p)) return /image|png|jpe?g|webp|gif|bmp|tiff/i.test(p) ? "image" : "binary";
    if (isUrl(p)) return "url";
    return "text";
}

// Patrones compartidos con scripts/clipsync.sh (se prueba que ambos coincidan con tests/clipboard-sensitive.json).
const SENSITIVE_PATTERNS = [
    /-----BEGIN [A-Z ]*PRIVATE KEY-----/,
    /(^|[^A-Za-z0-9])(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}/,
    /github_pat_[A-Za-z0-9_]{20,}/,
    /(^|[^A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}/,
    /xox[abprs]-[A-Za-z0-9-]{10,}/,
    /AKIA[0-9A-Z]{16}/,
    /eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{5,}/,
    /(password|passwd|contrase[^\s]{1,4}a|pwd|secret|token|api[_-]?key|apikey)[ \t]*[:=][ \t]*[^ \t]{4,}/i
];

function luhn(digits) {
    let sum = 0, alt = false;
    for (let i = digits.length - 1; i >= 0; i--) {
        let n = digits.charCodeAt(i) - 48;
        if (alt) { n *= 2; if (n > 9) n -= 9; }
        sum += n;
        alt = !alt;
    }
    return sum % 10 === 0;
}

function looksLikeCard(text) {
    const re = /(?:^|[^0-9])((?:[0-9][ -]?){12,18}[0-9])(?![0-9])/g;
    let m;
    while ((m = re.exec(text)) !== null) {
        const d = m[1].replace(/[ -]/g, "");
        if (d.length >= 13 && d.length <= 19 && luhn(d)) return true;
    }
    return false;
}

// Una sola «palabra» de 8–64 caracteres con al menos 3 de 4 clases (minúscula, mayúscula, dígito, símbolo): parece contraseña.
function looksLikePassword(text) {
    const t = text.replace(/\r?\n$/, "");
    if (t.length < 8 || t.length > 64 || /[ \t\r\n]/.test(t)) return false;
    if (/^(https?:\/\/|\/|~|\.\/)/.test(t) || /^[^@\s]+@[^@\s]+\.[a-z]{2,}$/i.test(t)) return false;
    if (/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(t)) return false;
    let classes = 0;
    if (/[a-z]/.test(t)) classes++;
    if (/[A-Z]/.test(t)) classes++;
    if (/[0-9]/.test(t)) classes++;
    if (/[^A-Za-z0-9]/.test(t)) classes++;
    return classes >= 3;
}

function isSensitive(text) {
    const t = String(text || "");
    if (t === "") return false;
    for (const re of SENSITIVE_PATTERNS) if (re.test(t)) return true;
    return looksLikeCard(t) || looksLikePassword(t);
}

const DEFAULT_EXCLUDED_APPS = ["org.keepassxc.KeePassXC", "keepassxc", "bitwarden", "1password", "Bitwarden", "org.gnome.seahorse.Application", "kwalletmanager5", "proton-pass", "Enpass"];

function appExcluded(cls, list) {
    const c = norm(cls);
    if (c === "") return false;
    return (list || []).some(x => norm(x) !== "" && c === norm(x));
}

// Consulta: palabras sueltas, "frases", -exclusión, tipo:(texto|imagen|url|enlace), fecha:(hoy|ayer|semana|mes|AAAA-MM-DD), fijados
function parseQuery(q) {
    const terms = [], not = [], phrases = [];
    const f = { tipo: null, fecha: null, fijados: false };
    const re = /"([^"]*)(?:"|$)|(\S+)/g;
    let m;
    while ((m = re.exec(String(q || ""))) !== null) {
        if (m[1] !== undefined) { if (m[1].trim() !== "") phrases.push(norm(m[1])); continue; }
        const w = m[2], lw = norm(w);
        let k;
        if ((k = /^(tipo|type):(.*)$/.exec(lw))) { f.tipo = k[2] === "enlace" || k[2] === "link" ? "url" : (k[2] === "imagen" || k[2] === "image" ? "image" : (k[2] === "texto" || k[2] === "text" ? "text" : (k[2] === "url" ? "url" : null))); continue; }
        if ((k = /^(fecha|date):(.*)$/.exec(lw))) { f.fecha = k[2]; continue; }
        if (lw === "fijados" || lw === "pin:si" || lw === "pinned") { f.fijados = true; continue; }
        if (lw.startsWith("-") && lw.length > 1) { not.push(lw.slice(1)); continue; }
        terms.push(lw);
    }
    return { terms: terms, not: not, phrases: phrases, filters: f };
}

// Rango [inicio, fin) en milisegundos para hoy, ayer, semana (7 días), mes (30 días) o AAAA-MM-DD.
// Usa medianoches locales (no suma 24 h), así funciona también en días con cambio de hora.
function dayStart(y, mo, d) { return new Date(y, mo, d).getTime(); }

function dateRange(spec, now) {
    const n = new Date(now);
    const y = n.getFullYear(), mo = n.getMonth(), d = n.getDate();
    const t0 = dayStart(y, mo, d), tomorrow = dayStart(y, mo, d + 1);
    const back = k => dayStart(y, mo, d - k);
    if (spec === "hoy" || spec === "today") return [t0, tomorrow];
    if (spec === "ayer" || spec === "yesterday") return [back(1), t0];
    if (spec === "semana" || spec === "week") return [back(6), tomorrow];
    if (spec === "mes" || spec === "month") return [back(29), tomorrow];
    const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(spec || "");
    if (!m) return null;
    const Y = +m[1], M = +m[2] - 1, D = +m[3];
    const s0 = new Date(Y, M, D);
    if (s0.getFullYear() !== Y || s0.getMonth() !== M || s0.getDate() !== D) return null;   // 2026-02-30 no existe
    return [s0.getTime(), dayStart(Y, M, D + 1)];
}

// items: [{ id, preview, ts?, type?, pinned? }]  → mismos elementos filtrados (el orden se conserva)
function searchClips(items, query, now) {
    const q = parseQuery(query);
    const range = q.filters.fecha ? dateRange(q.filters.fecha, now || Date.now()) : null;
    return (items || []).filter(it => {
        const text = norm(it.preview);
        const type = it.type || clipType(it.preview);
        if (q.filters.tipo && type !== q.filters.tipo) return false;
        if (q.filters.fijados && !it.pinned) return false;
        if (q.filters.fecha) {
            if (!range || !(it.ts > 0)) return false;
            if (it.ts < range[0] || it.ts >= range[1]) return false;
        }
        for (const w of q.terms) if (!text.includes(w)) return false;
        for (const p of q.phrases) if (!text.includes(p)) return false;
        for (const n of q.not) if (text.includes(n)) return false;
        return true;
    });
}

// Marca la primera vez que se vio cada id (para filtrar por fecha) y limpia los ids que ya no existen.
function stampSeen(seen, ids, now) {
    const out = {};
    const known = seen || {};
    const first = Object.keys(known).length === 0;
    for (const id of ids) out[id] = known[id] !== undefined ? known[id] : (first ? 0 : now);
    return out;
}

function validName(n) { return typeof n === "string" && n.trim() !== "" && n.trim().length <= 60; }
