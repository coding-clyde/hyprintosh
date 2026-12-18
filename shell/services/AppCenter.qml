pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "appcenter.js" as M

// Centro de aplicaciones: pacman, AUR (yay/paru) y flatpak. La lógica de texto está en appcenter.js (probada).
// Nunca ejecuta nada sin una acción explícita de la interfaz. Desinstalar muestra antes lo que se irá.
Singleton {
    id: root

    property bool open: false
    function toggle() { open = !open; }

    // ---- estado ----
    property var caps: ({ pacman: false, flatpak: false, kitty: false, pkexec: false, checkupdates: false, helper: "" })
    property bool detected: false
    property string phase: "idle"            // idle | detect | search | installed | updates | install | remove | upgrade | preview
    readonly property bool busy: phase !== "idle"
    property string status: ""
    property var log: []                     // salida en vivo
    property var results: []                 // búsqueda
    property var installed: []               // instalados (pacman -Qe y flatpak)
    property var updates: []                 // actualizaciones disponibles
    property var pendingRemove: null         // { item, lines } a la espera de confirmación
    property string query: ""

    // ---- cola de comandos ----
    property var _steps: []
    property var _outs: ({})
    property var _fails: ({})
    property var _onAll: null
    property var _cur: null
    property string _out: ""
    property bool _halt: true

    function _line(l) { log = log.concat([l]).slice(-400); }

    function _anyFail() {
        for (const k in _fails) if (_fails[k]) return true;
        return false;
    }

    function _advance() {
        if (_steps.length === 0 || (_halt && _anyFail())) {
            const ok = !_anyFail();
            const cb = _onAll, outs = _outs, fails = _fails;
            _onAll = null;
            _cur = null;
            phase = "idle";
            if (cb) cb(outs, fails, ok);
            return;
        }
        _cur = _steps[0];
        _steps = _steps.slice(1);
        _out = "";
        exec.command = _cur.argv;
        exec.running = true;
    }

    // steps: [{ tag, argv, okCodes? }]. halt: parar al primer fallo (acciones) o seguir (consultas).
    function _chain(steps, nextPhase, onAll, opts) {
        if (busy) return false;
        const o = opts || {};
        if (o.clearLog) log = [];
        _steps = steps.slice();
        _outs = ({});
        _fails = ({});
        _onAll = onAll || null;
        _halt = o.halt !== false;
        phase = nextPhase;
        _advance();
        return true;
    }

    Process {
        id: exec
        stdout: SplitParser {
            onRead: line => { root._out += line + "\n"; root._line(line); }
        }
        stderr: SplitParser {
            onRead: line => root._line("! " + line)
        }
        onExited: code => {
            const c = root._cur;
            if (c) {
                const ok = code === 0 || (c.okCodes || []).indexOf(code) >= 0;
                root._outs[c.tag] = root._out;
                root._fails[c.tag] = !ok;
                if (!ok) root._line("Código de salida " + code + " en " + c.argv[0] + ".");
            }
            root._advance();
        }
    }

    // ---- detección ----
    function detect() {
        if (busy) return false;
        return _chain([{ tag: "detect", argv: M.detectArgv() }], "detect", function (outs) {
            caps = M.parseDetect(outs.detect);
            detected = true;
            status = caps.pacman ? "" : "No se encuentra pacman: este centro solo funciona en Arch y derivados.";
            refreshInstalled();
        }, { halt: false });
    }

    // Pasos que leen lo instalado (siempre se piden, para marcar lo que ya está).
    function _installedSteps() {
        const s = [];
        if (caps.pacman) s.push({ tag: "explicit", argv: M.listExplicitArgv(), okCodes: [1] });
        if (caps.flatpak) s.push({ tag: "flatpakList", argv: M.listFlatpakArgv() });
        return s;
    }
    function _readInstalled(outs) {
        const pac = M.parsePacmanExplicit(outs.explicit || "");
        const fp = M.parseFlatpakList(outs.flatpakList || "");
        return M.merge([pac, fp]);
    }

    // ---- buscar ----
    function search(q) {
        const t = String(q || "").trim();
        if (busy) return false;
        if (!caps.pacman && !caps.flatpak) { status = "No hay pacman ni flatpak que consultar."; return false; }
        if (M.validQuery(t) === null) { status = "Escribe al menos dos caracteres (sin empezar por «-»)."; return false; }
        query = t;
        const steps = _installedSteps();
        if (caps.pacman) steps.push({ tag: "pacman", argv: M.pacmanSearchArgv(t), okCodes: [1] });
        if (caps.helper) steps.push({ tag: "aur", argv: M.helperSearchArgv(caps.helper, t), okCodes: [1] });
        if (caps.flatpak) steps.push({ tag: "flatpak", argv: M.flatpakSearchArgv(t) });
        status = "Buscando «" + t + "»…";
        return _chain(steps, "search", function (outs, fails) {
            installed = _readInstalled(outs);
            const found = M.merge([
                M.parsePacmanSearch(outs.pacman || ""),
                M.parsePacmanSearch(outs.aur || "").map(e => Object.assign(e, { source: "aur" })),
                M.markFlatpakInstalled(M.parseFlatpakSearch(outs.flatpak || ""), M.parseFlatpakList(outs.flatpakList || ""))
            ]);
            results = found;
            const failed = Object.keys(fails).filter(k => fails[k] && k !== "explicit" && k !== "flatpakList");
            status = found.length ? found.length + " resultados" + (failed.length ? " (algunas fuentes fallaron: " + failed.join(", ") + ")" : "")
                                  : "Sin resultados para «" + t + "»" + (failed.length ? ". Fallaron: " + failed.join(", ") : "");
        }, { halt: false, clearLog: false });
    }

    // ---- instalados ----
    function refreshInstalled() {
        const steps = _installedSteps();
        if (steps.length === 0) return false;
        status = "Leyendo lo instalado…";
        return _chain(steps, "installed", function (outs) {
            installed = _readInstalled(outs);
            status = installed.length + " aplicaciones instaladas.";
        }, { halt: false, clearLog: false });
    }

    // ---- actualizaciones ----
    function checkUpdates() {
        const steps = _installedSteps();
        if (caps.pacman) steps.push({ tag: "pacmanUpd", argv: M.pacmanUpdatesArgv(caps.checkupdates), okCodes: [1, 2] });
        if (caps.helper) steps.push({ tag: "aurUpd", argv: M.helperUpdatesArgv(caps.helper), okCodes: [1] });
        if (caps.flatpak) steps.push({ tag: "flatpakUpd", argv: M.flatpakUpdatesArgv() });
        if (steps.length === 0) return false;
        status = "Buscando actualizaciones…";
        return _chain(steps, "updates", function (outs) {
            installed = _readInstalled(outs);
            const fpInst = M.parseFlatpakList(outs.flatpakList || "");
            const list = M.merge([
                M.parsePacmanUpdates(outs.pacmanUpd || "", "pacman"),
                M.parsePacmanUpdates(outs.aurUpd || "", "aur"),
                M.attachFlatpakScope(M.parseFlatpakUpdates(outs.flatpakUpd || ""), fpInst)
            ]);
            updates = list;
            status = list.length ? list.length + " actualizaciones disponibles." : (caps.checkupdates ? "Todo está al día." : "Todo está al día según la base local. Para estar seguro, sincroniza con «sudo pacman -Sy».");
        }, { halt: false, clearLog: false });
    }

    // ---- instalar (acción explícita desde la interfaz) ----
    function install(item) {
        if (busy) return false;
        let argv = null;
        if (item.source === "pacman") {
            if (!caps.pkexec) { status = "Falta pkexec para instalar con pacman."; return false; }
            argv = M.pacmanInstallArgv(item.id);
        } else if (item.source === "aur") {
            if (!caps.kitty || !caps.helper) { status = "Para AUR hacen falta kitty y yay o paru."; return false; }
            argv = M.helperInstallArgv("kitty", caps.helper, item.id);
        } else if (item.source === "flatpak") {
            argv = M.flatpakInstallArgv(item.remote || "flathub", item.id);
        }
        if (!argv) { status = "No se puede instalar: nombre no válido."; return false; }
        status = "Instalando " + item.name + "…";
        return _chain([{ tag: "install", argv: argv }], "install", function (outs, fails, ok) {
            status = ok ? item.name + " instalado." : "No se pudo instalar " + item.name + ". Mira el registro.";
            refreshInstalled();
        }, { clearLog: true });
    }

    // ---- desinstalar: primero vista previa ----
    function previewRemove(item) {
        if (busy || !item.installed) return false;
        if (item.source === "flatpak") {
            pendingRemove = { item: item, lines: [item.id + " (" + (item.installation === "system" ? "sistema" : "usuario") + ")"] };
            return true;
        }
        const argv = M.pacmanRemovePreviewArgv(item.id);
        if (!argv) { status = "Nombre no válido."; return false; }
        status = "Calculando qué se irá…";
        return _chain([{ tag: "preview", argv: argv }], "preview", function (outs, fails, ok) {
            if (!ok) { status = "pacman no pudo calcular la desinstalación. Mira el registro."; return; }
            pendingRemove = { item: item, lines: M.previewLines(outs.preview) };
            status = "";
        }, { clearLog: true });
    }

    function confirmRemove() {
        const p = pendingRemove;
        if (!p || busy) return false;
        const it = p.item;
        const argv = it.source === "flatpak" ? M.flatpakRemoveArgv(it.id, it.installation) : M.pacmanRemoveArgv(it.id);
        if (!argv) { status = "Nombre no válido."; return false; }
        pendingRemove = null;
        status = "Desinstalando " + it.name + "…";
        return _chain([{ tag: "remove", argv: argv }], "remove", function (outs, fails, ok) {
            status = ok ? it.name + " desinstalado." : "No se pudo desinstalar " + it.name + ". Mira el registro.";
            refreshInstalled();
        }, { clearLog: true });
    }
    function cancelRemove() { pendingRemove = null; }

    // ---- actualizar ----
    // Una aplicación de flatpak se actualiza sola; pacman y AUR se actualizan de golpe en una terminal (evita actualizaciones parciales).
    function updateItem(item) {
        if (busy) return false;
        if (item.source !== "flatpak") { status = "Las de pacman y AUR se actualizan todas juntas (botón «Actualizar todo»)."; return false; }
        const argv = M.flatpakUpdateArgv(item.id, item.installation);
        if (!argv) { status = "Identificador no válido."; return false; }
        status = "Actualizando " + item.name + "…";
        return _chain([{ tag: "update", argv: argv }], "upgrade", function (outs, fails, ok) {
            status = ok ? item.name + " actualizado." : "No se pudo actualizar " + item.name + ". Mira el registro.";
            checkUpdates();
        }, { clearLog: true });
    }

    function upgradeRepos() {
        if (busy) return false;
        const steps = [];
        const p = M.pacmanUpgradeAllArgv(caps.kitty ? "kitty" : "");
        if (caps.pacman) {
            if (!p) { status = "Hace falta kitty para actualizar pacman en terminal."; return false; }
            steps.push({ tag: "pacmanUpgrade", argv: p });
        }
        const h = M.helperUpgradeAllArgv("kitty", caps.helper);
        if (h) steps.push({ tag: "aurUpgrade", argv: h });
        if (steps.length === 0) { status = "Nada que actualizar en terminal."; return false; }
        status = "Abriendo la terminal para actualizar…";
        return _chain(steps, "upgrade", function () {
            status = "Actualización terminada. Revisa la terminal y el registro.";
            checkUpdates();
        }, { halt: false, clearLog: true });
    }
}
