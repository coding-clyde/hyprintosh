.pragma library

// Centro de aplicaciones: analizadores puros de pacman, AUR (yay/paru) y flatpak, y constructores de argv.
// Nada aquí ejecuta nada. Todo texto del usuario pasa por validadores antes de llegar a un argv.

// ---- validación (el texto del usuario nunca llega a una shell) ----
function validQuery(q) {
    const t = String(q || "").trim();
    return t.length >= 2 && t.length <= 100 && t.charAt(0) !== "-" && /^[\w@.+ :\/-]+$/.test(t) ? t : null;
}
// Nombres de paquetes de pacman/AUR (AUR admite mayúsculas): letras, dígitos y @._+- ; sin guion inicial.
function validPkg(n) {
    const t = String(n || "");
    return /^[A-Za-z0-9@._+][A-Za-z0-9@._+-]*$/.test(t) ? t : null;
}
// Identificadores de flatpak: reverse-DNS (org.gnome.Calculator).
function validAppId(id) {
    const t = String(id || "");
    return /^[A-Za-z][A-Za-z0-9_-]*(\.[A-Za-z0-9_-]+){2,}$/.test(t) ? t : null;
}
function validRemote(r) {
    const t = String(r || "");
    return /^[A-Za-z0-9_.-]+$/.test(t) ? t : null;
}

// ---- detección ----
// Una sola orden fija, sin texto del usuario. Devuelve los nombres de los programas que existen.
function detectArgv() {
    return ["sh", "-c", 'for c in pacman yay paru flatpak kitty pkexec checkupdates; do command -v "$c" >/dev/null 2>&1 && echo "$c"; done; true'];
}
function parseDetect(text) {
    const set = {};
    String(text || "").split("\n").forEach(function (l) { const t = l.trim(); if (t) set[t] = true; });
    return {
        pacman: !!set.pacman, flatpak: !!set.flatpak, kitty: !!set.kitty, pkexec: !!set.pkexec,
        checkupdates: !!set.checkupdates,
        helper: set.paru ? "paru" : (set.yay ? "yay" : "")
    };
}

// ---- pacman ----
// Formato de "pacman -Ss":
//   core/linux 6.18.1.arch1-1 [instalado]          (en inglés: [installed])
//       The Linux kernel and modules
//   extra/firefox 146.0-1 [installed: 145.0-1]
// Las líneas de AUR llevan "aur/nombre versión (+votos popularidad)".
var INSTALLED_RE = /\[installed(?:: ([^\]]+))?\]/;
function parsePacmanSearch(text) {
    const out = [];
    let cur = null;
    String(text || "").split("\n").forEach(function (raw) {
        if (raw === "") return;
        if (/^\s/.test(raw)) {
            if (cur) cur.description = (cur.description ? cur.description + " " : "") + raw.trim();
            return;
        }
        const m = /^(\S+?)\/(\S+)\s+(\S+)(.*)$/.exec(raw);
        if (!m) { cur = null; return; }
        const inst = INSTALLED_RE.exec(m[4]);
        cur = {
            source: "pacman", repo: m[1], name: m[2], version: m[3], description: "",
            installed: !!inst, installedVersion: inst ? (inst[1] || m[3]) : "", id: m[2]
        };
        if (m[1] === "aur") cur.source = "aur";
        out.push(cur);
    });
    return out;
}

// "pacman -Qe": "nombre versión" (instalados explícitamente).
function parsePacmanExplicit(text) {
    const out = [];
    String(text || "").split("\n").forEach(function (l) {
        const m = /^(\S+)\s+(\S+)\s*$/.exec(l);
        if (m) out.push({ source: "pacman", name: m[1], id: m[1], version: m[2] });
    });
    return out;
}

// "pacman -Qu" / "checkupdates" / "yay -Qua": "nombre antigua -> nueva" (a veces con " [ignored]").
function parsePacmanUpdates(text, source) {
    const out = [];
    String(text || "").split("\n").forEach(function (l) {
        const m = /^(\S+)\s+(\S+)\s+->\s+(\S+)/.exec(l);
        if (m) out.push({ source: source || "pacman", name: m[1], id: m[1], from: m[2], version: m[3] });
    });
    return out;
}

// ---- flatpak ----
// Con --columns sale TSV. Si flatpak imprime cabecera (Application ID, Name...), se salta.
function splitColumns(text) {
    const rows = [];
    String(text || "").split("\n").forEach(function (l) {
        if (l.trim() === "") return;
        rows.push(l.split("\t").map(function (c) { return c.trim(); }));
    });
    if (rows.length && /^(application|name|application id)$/i.test(rows[0][0] || "")) rows.shift();
    return rows;
}

function parseFlatpakSearch(text) {
    const seen = {}, out = [];
    splitColumns(text).forEach(function (c) {
        // application, name, description, version, branch, remotes
        const id = c[0] || "";
        if (!id || seen[id]) return;
        seen[id] = true;
        out.push({ source: "flatpak", id: id, name: c[1] || id, description: c[2] || "", version: c[3] || "",
                   branch: c[4] || "", remote: (c[5] || "").split(",")[0].trim(), installed: false, installation: "" });
    });
    return out;
}

function parseFlatpakList(text) {
    // application, name, version, branch, origin, installation
    return splitColumns(text).filter(function (c) { return c[0]; }).map(function (c) {
        return { source: "flatpak", id: c[0], name: c[1] || c[0], version: c[2] || "", branch: c[3] || "",
                 remote: c[4] || "", installation: c[5] || "user", installed: true };
    });
}

function parseFlatpakUpdates(text) {
    // application, name, version, branch, origin
    return splitColumns(text).filter(function (c) { return c[0]; }).map(function (c) {
        return { source: "flatpak", id: c[0], name: c[1] || c[0], version: c[2] || "", branch: c[3] || "",
                 remote: c[4] || "", installation: "", from: "" };
    });
}

// Marca como instaladas las búsquedas de flatpak que ya están en la lista de instaladas.
function markFlatpakInstalled(found, installed) {
    const by = {};
    installed.forEach(function (i) { by[i.id] = i; });
    found.forEach(function (f) {
        const i = by[f.id];
        if (i) { f.installed = true; f.installation = i.installation; f.installedVersion = i.version; }
    });
    return found;
}

// Deja, para cada instalación, la versión instalada y la scope (user/system) de flatpak updates.
function attachFlatpakScope(updates, installed) {
    const by = {};
    installed.forEach(function (i) { by[i.id] = i; });
    updates.forEach(function (u) {
        const i = by[u.id];
        if (i) { u.installation = i.installation; u.from = i.version; }
        else u.installation = "user";
    });
    return updates;
}

// ---- argv de búsqueda y listados (solo lectura, sin pkexec) ----
function pacmanSearchArgv(q) { const v = validQuery(q); return v ? ["pacman", "-Ss", v] : null; }
function helperSearchArgv(helper, q) { const v = validQuery(q); return helper && v ? [helper, "-Ssa", v] : null; }
function flatpakSearchArgv(q) {
    const v = validQuery(q);
    return v ? ["flatpak", "search", "--columns=application,name,description,version,branch,remotes", v] : null;
}
function listExplicitArgv() { return ["pacman", "-Qe"]; }
function listFlatpakArgv() { return ["flatpak", "list", "--app", "--columns=application,name,version,branch,origin,installation"]; }
// checkupdates sincroniza una base temporal (no toca la del sistema); si falta, pacman -Qu usa la local (puede estar vieja).
function pacmanUpdatesArgv(hasCheckupdates) { return hasCheckupdates ? ["checkupdates"] : ["pacman", "-Qu"]; }
function helperUpdatesArgv(helper) { return helper ? [helper, "-Qua"] : null; }
function flatpakUpdatesArgv() { return ["flatpak", "remote-ls", "--updates", "--app", "--columns=application,name,version,branch,origin"]; }

// ---- acciones (cada una devuelve argv o null si la entrada no es válida) ----
// Instalar en pacman: pkexec para la contraseña gráfica. --noconfirm porque no hay terminal para responder;
// la confirmación la ha dado el usuario en la interfaz y --needed evita reinstalar lo que ya está.
function pacmanInstallArgv(name) {
    const p = validPkg(name);
    return p ? ["pkexec", "pacman", "-S", "--needed", "--noconfirm", p] : null;
}
// AUR: siempre en terminal interactiva (compila y pregunta cosas). --hold deja la ventana abierta al terminar.
function helperInstallArgv(kitty, helper, name) {
    const p = validPkg(name);
    return kitty && helper && p ? [kitty, "--hold", "-e", helper, "-S", "--needed", p] : null;
}
// Quitar con pacman: primero se muestra qué se irá (pacman -Rns --print), sin privilegios.
function pacmanRemovePreviewArgv(name) {
    const p = validPkg(name);
    return p ? ["pacman", "-Rns", "--print", p] : null;
}
function pacmanRemoveArgv(name) {
    const p = validPkg(name);
    return p ? ["pkexec", "pacman", "-Rns", "--noconfirm", p] : null;
}
// Actualizar todo con pacman: va en terminal con sudo para poder leer avisos y responder (no se hace por paquete: evita actualizaciones parciales).
function pacmanUpgradeAllArgv(kitty) { return kitty ? [kitty, "--hold", "-e", "sudo", "pacman", "-Syu"] : null; }
// Actualizar todo lo de AUR, en terminal (el helper compila y pregunta).
function helperUpgradeAllArgv(kitty, helper) { return kitty && helper ? [kitty, "--hold", "-e", helper, "-Sua"] : null; }

function flatpakScope(installation) { return installation === "system" ? ["--system"] : ["--user"]; }
function flatpakInstallArgv(remote, id) {
    const r = validRemote(remote), i = validAppId(id);
    return r && i ? ["flatpak", "install", "--user", "-y", "--noninteractive", r, i] : null;
}
// Instalaciones de sistema necesitan privilegios; las de usuario no.
function flatpakUpdateArgv(id, installation) {
    const i = validAppId(id);
    if (!i) return null;
    const base = ["flatpak", "update"].concat(flatpakScope(installation), ["-y", "--noninteractive", i]);
    return installation === "system" ? ["pkexec"].concat(base) : base;
}
function flatpakRemoveArgv(id, installation) {
    const i = validAppId(id);
    if (!i) return null;
    const base = ["flatpak", "uninstall"].concat(flatpakScope(installation), ["-y", "--noninteractive", i]);
    return installation === "system" ? ["pkexec"].concat(base) : base;
}

// ---- utilidades ----
function sortByName(list) {
    return list.slice().sort(function (a, b) { return a.name.localeCompare(b.name); });
}

// Une resultados de varias fuentes, sin duplicados de la misma fuente+id; las de pacman van antes que AUR.
function merge(lists) {
    const seen = {}, out = [];
    lists.forEach(function (l) {
        l.forEach(function (e) {
            const k = e.source + ":" + e.id;
            if (seen[k]) return;
            seen[k] = true;
            out.push(e);
        });
    });
    const rank = { pacman: 0, flatpak: 1, aur: 2 };
    return out.sort(function (a, b) { return (rank[a.source] - rank[b.source]) || a.name.localeCompare(b.name); });
}

// Texto de la vista previa de una desinstalación con pacman: lista de paquetes que devuelve --print.
function previewLines(text) {
    return String(text || "").split("\n").map(function (l) { return l.trim(); }).filter(function (l) { return l !== ""; });
}
