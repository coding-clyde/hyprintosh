pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "timemachine.js" as M

// Time Machine: copias incrementales con rsync --link-dest. Toda la lógica pura está en timemachine.js (probada).
// Solo se ejecutan argv (nunca sh -c con texto del usuario). Un único proceso: los pasos se encadenan en onExited.
Singleton {
    id: root

    readonly property alias options: cfg

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hyprintosh/timemachine.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            else
                console.warn("[hyprintosh] Time Machine: configuración ilegible:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: cfg
            property string dest: ""
            property var sources: [Quickshell.env("HOME") || "/home"]
            property var excludes: M.DEFAULT_EXCLUDES
            property bool enabled: false
            property int intervalHours: 4
            property int minFreeGiB: 2
            property real lastRunMs: 0
            property string lastStatus: ""
            property var retention: ({ hourly: 24, daily: 14, weekly: 8, monthly: 12 })
        }
    }

    // ---- ventana ----
    property bool open: false
    function toggle() { open = !open; }

    // Etiqueta legible de un sello (AAAA-MM-DD_HHMMSS -> fecha y hora).
    function label(name) {
        const d = M.parseStamp(name);
        return d ? Qt.formatDateTime(d, "ddd d MMM yyyy · HH:mm:ss") : name;
    }
    function fmtBytes(b) {
        if (!(b >= 0)) return "";
        if (b < 1024) return b + " B";
        if (b < 1048576) return (b / 1024).toFixed(0) + " KiB";
        if (b < 1073741824) return (b / 1048576).toFixed(1) + " MiB";
        return (b / 1073741824).toFixed(2) + " GiB";
    }

    // ---- estado de ejecución (no se guarda) ----
    property string phase: "idle"          // idle | probe | copy | prune | restore | list | diff | disks
    readonly property bool busy: phase !== "idle"
    property string status: ""
    property var log: []                   // últimas líneas de rsync y de los comandos
    property var snapshots: []             // sellos, del más antiguo al más reciente
    property string latest: ""
    property real freeGiB: NaN
    property string fstype: ""
    property var listing: []               // entradas de la carpeta examinada dentro de una copia
    property var diffItems: []             // cambios entre la copia y el origen
    property var disks: []                 // discos extraíbles con sistema de archivos admitido

    // ---- cola de pasos ----
    property var _steps: []
    property var _onDone: null
    property var _cur: null
    property string _out: ""
    property bool _failed: false

    function _line(l) {
        _out += l + "\n";
        log = log.concat([l]).slice(-300);
    }

    function _advance() {
        if (_failed || _steps.length === 0) {
            const ok = !_failed;
            const cb = _onDone;
            _onDone = null;
            _cur = null;
            phase = "idle";
            if (cb) cb(ok, _out);
            return;
        }
        _cur = _steps[0];
        _steps = _steps.slice(1);
        exec.command = _cur;
        exec.running = true;
    }

    function _runSteps(steps, nextPhase, onDone) {
        if (busy) return false;
        _steps = steps.slice();
        _onDone = onDone || null;
        _out = "";
        _failed = false;
        phase = nextPhase;
        _advance();
        return true;
    }

    function _stepDone(code) {
        // rsync: 24 (ficheros que desaparecen) y 23 (errores parciales) no son fallos totales.
        const r = _cur && _cur[0] === "rsync" ? M.interpretExit(code)
                                              : { ok: code === 0, level: code === 0 ? "ok" : "error" };
        if (!r.ok) {
            _failed = true;
            _line("Código de salida " + code + " en " + (_cur ? _cur[0] : "?"));
        } else if (r.level === "warning") {
            _line("Aviso: algunos archivos no se pudieron copiar (código " + code + ").");
        }
        _advance();
    }

    Process {
        id: exec
        stdout: SplitParser { onRead: line => root._line(line) }
        stderr: SplitParser { onRead: line => root._line(line) }
        onExited: code => root._stepDone(code)
    }

    // ---- copia ----
    // auto: true desde el calendario (solo si el disco está montado); false con el botón.
    function copyNow(auto) {
        if (busy) return false;
        if (!cfg.dest) {
            if (!auto) status = "Elige primero una carpeta o disco de destino.";
            return false;
        }
        status = auto ? "Copia automática…" : "Comprobando el destino…";
        return _runSteps([M.probeArgv(cfg.dest, cfg.sources)], "probe", function (ok, out) {
            if (!ok) { status = "No se pudo comprobar el destino. Mira el registro."; return; }
            const p = M.parseProbe(out, cfg.sources.length);
            snapshots = p.snapshots;
            latest = p.latest;
            freeGiB = p.availBytes / 1073741824;
            fstype = p.fstype;
            const pre = M.preflight({ dest: cfg.dest, sources: cfg.sources, requireMount: auto,
                                      minFreeBytes: cfg.minFreeGiB * 1073741824 }, p);
            if (!pre.ok) {
                status = pre.errors.join(" ");
                return;
            }
            const name = M.stamp(new Date());
            const plan = M.runPlan({ dest: cfg.dest, sources: cfg.sources, excludes: cfg.excludes }, name, p.latest);
            status = "Copiando a " + name + "…";
            _runSteps(plan.steps, "copy", function (okCopy, outCopy) {
                if (!okCopy) {
                    status = "La copia falló. Mira el registro; la copia incompleta se borrará en la próxima pasada.";
                    cfg.lastStatus = status;
                    return;
                }
                const st = M.parseStats(outCopy);
                cfg.lastRunMs = Date.now();
                cfg.lastStatus = "Copia " + name + ": " + M.gib(st.bytes) + " nuevos en " + st.files + " archivos.";
                root.latest = name;
                root.snapshots = p.snapshots.concat([name]);
                _prune(name, p.snapshots.concat([name]));
            });
        });
    }

    function _prune(newest, all) {
        const keep = M.retain(all, cfg.retention);
        const argvs = keep.remove.map(n => M.pruneArgv(cfg.dest, n)).filter(a => a !== null);
        status = cfg.lastStatus;
        if (argvs.length === 0) { root.snapshots = keep.keep.slice().sort(); return; }
        _runSteps(argvs, "prune", function (ok) {
            root.snapshots = keep.keep.slice().sort();
            if (!ok) status = cfg.lastStatus + " Algunas copias antiguas no se pudieron borrar.";
            else status = cfg.lastStatus + " Se borraron " + argvs.length + " copias antiguas.";
        });
    }

    // Llamado por el temporizador: solo copia si toca según la frecuencia y el disco está montado.
    function _tick() {
        if (!cfg.enabled || busy) return;
        if (!M.shouldRun({ enabled: cfg.enabled, running: busy, nowMs: Date.now(), lastMs: cfg.lastRunMs,
                           intervalHours: cfg.intervalHours, destAvailable: true })) return;
        copyNow(true);
    }

    Timer {
        interval: 300000          // cada 5 min se mira si toca copiar
        running: cfg.enabled
        repeat: true
        onTriggered: root._tick()
    }

    // ---- restaurar ----
    // original: ruta absoluta del archivo o carpeta tal como estaba. mode: "keep" (no pisa) | "overwrite" (guarda lo actual con sufijo).
    function restore(name, original, targetDir, mode) {
        if (busy) return false;
        const argv = M.restoreArgv(cfg.dest, name, original, targetDir || "", mode, M.stamp(new Date()));
        if (!argv) { status = "Ruta o copia no válida."; return false; }
        status = "Restaurando…";
        return _runSteps([argv], "restore", function (ok) {
            const dir = targetDir || original.split("/").slice(0, -1).join("/") || "/";
            status = ok ? "Restaurado en " + dir + (mode === "keep" ? ". Lo que ya existía se dejó como estaba." : ". Lo anterior quedó con sufijo .pre-restore.")
                        : "Error al restaurar. Mira el registro.";
        });
    }

    // ---- examinar una copia ----
    // dir: ruta absoluta original ("" = las carpetas de origen). Devuelve entradas en listing.
    function browse(name, dir) {
        if (busy) return false;
        if (!dir) {
            listing = cfg.sources.map(s => ({ type: "d", size: 0, mtime: 0, path: s, name: s.split("/").pop() || s }));
            return true;
        }
        if (!M.isStamp(name)) return false;
        return _runSteps([M.listArgv(M.pathInSnapshot(cfg.dest, name, dir))], "list", function (ok, out) {
            listing = ok ? M.parseList(out).map(e => Object.assign(e, { path: M.normalize(dir + "/" + e.path) })) : [];
            if (!ok) status = "No se pudo leer esa carpeta en la copia.";
        });
    }

    // Busca por nombre dentro de una copia. Resultados en listing con la ruta original.
    function search(name, query) {
        if (busy || !M.isStamp(name) || !query.trim()) return false;
        const base = M.snapshotPath(cfg.dest, name);
        return _runSteps([M.searchArgv(base, query.trim())], "list", function (ok, out) {
            listing = ok ? M.parseList(out).map(e => Object.assign(e, { path: "/" + e.path })) : [];
            status = listing.length ? "" : "Sin resultados en esta copia.";
        });
    }

    // Cambios entre una copia y el origen actual (contenido, no solo fecha).
    function diff(name, source) {
        if (busy || !M.isStamp(name)) return false;
        status = "Comparando…";
        return _runSteps([M.diffArgv(M.pathInSnapshot(cfg.dest, name, source), source, cfg.excludes)], "diff", function (ok, out) {
            diffItems = ok ? M.parseDiff(out) : [];
            status = ok ? "Cambios desde esa copia: " + diffItems.length : "Error al comparar. Mira el registro.";
        });
    }

    // ---- discos ----
    function refreshDisks() {
        if (busy) return false;
        return _runSteps([["lsblk", "-J", "-o", "NAME,LABEL,RM,HOTPLUG,TRAN,MOUNTPOINT,SIZE,FSTYPE"]], "disks", function (ok, out) {
            disks = ok ? M.parseLsblk(out) : [];
        });
    }

    // ---- configuración ----
    function setDest(p) {
        const t = String(p || "").trim();
        if (t !== "" && t.charAt(0) !== "/") { status = "El destino debe ser una ruta absoluta."; return false; }
        cfg.dest = t;
        status = "";
        return true;
    }
    function addSource(p) {
        const t = M.normalize(String(p || "").trim());
        if (String(p || "").trim().charAt(0) !== "/") { status = "El origen debe ser una ruta absoluta."; return false; }
        if (cfg.sources.indexOf(t) < 0) cfg.sources = cfg.sources.concat([t]);
        return true;
    }
    function removeSource(p) { cfg.sources = cfg.sources.filter(s => s !== p); }
    function setExcludes(text) {
        cfg.excludes = String(text).split(",").map(s => s.trim()).filter(s => s !== "");
    }
    function resetExcludes() { cfg.excludes = M.DEFAULT_EXCLUDES.slice(); }
}
