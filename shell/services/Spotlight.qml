pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "calc.js" as Calc

// Lógica de Spotlight: busca en datos reales del sistema y ejecuta el resultado elegido.
Singleton {
    id: root

    property bool open: false
    property string query: ""
    property int selected: 0
    property var fileHits: []

    function toggle() { open ? close() : show() }
    function show() { Panels.close(); query = ""; selected = 0; fileHits = []; open = true }
    function close() { open = false }

    function move(delta) {
        if (results.length === 0)
            return;
        selected = (selected + delta + results.length) % results.length;
    }

    function activate(r) {
        if (!r)
            return;
        if (r.history)
            remember(r.history);
        close();
        r.run();
    }

    function remember(item) {
        const list = Settings.options.spotlightHistory.filter(h => (h.id ?? h.path) !== (item.id ?? item.path));
        list.unshift(item);
        Settings.options.spotlightHistory = list.slice(0, 15);
    }

    function clearHistory() { Settings.options.spotlightHistory = [] }

    // "?texto" busca dentro del contenido de documentos (SmartSearch).
    readonly property bool contentMode: query.trimStart().startsWith("?")

    onQueryChanged: {
        selected = 0;
        if (contentMode) {
            fileHits = [];
            contentDebounce.restart();
            return;
        }
        if (query.trim().length < 2)
            fileHits = [];
        debounce.restart();
    }

    Timer {
        id: contentDebounce
        interval: 220
        onTriggered: SmartSearch.search(root.query.trimStart().slice(1))
    }

    Timer {
        id: debounce
        interval: 180
        onTriggered: {
            fileSearch.running = false;
            if (root.query.trim().length >= 2)
                fileSearch.running = true;
        }
    }

    // Archivos y carpetas del directorio personal (fd si existe; si no, find).
    Process {
        id: fileSearch
        command: ["sh", "-c", `
            q="$1"
            if command -v fd >/dev/null; then
              fd -i -F -a -t d --max-results 12 -E .cache -E .git -E node_modules -- "$q" "$HOME" | sed 's/^/d\t/'
              fd -i -F -a -t f --max-results 20 -E .cache -E .git -E node_modules -- "$q" "$HOME" | sed 's/^/f\t/'
            else
              find "$HOME" -maxdepth 5 \\( -name .cache -o -name .git -o -name node_modules \\) -prune -o \\
                -iname "*$q*" \\( -type d -printf 'd\\t%p\\n' -o -type f -printf 'f\\t%p\\n' \\) | head -32
            fi`, "sh", root.query.trim()]
        stdout: StdioCollector {
            onStreamFinished: {
                const hits = [];
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab > 0)
                        hits.push({ dir: line[0] === "d", path: line.slice(tab + 1) });
                }
                root.fileHits = hits;
            }
        }
    }

    function score(entry, q) {
        const name = entry.name.toLowerCase();
        if (name === q) return 120;
        if (name.startsWith(q)) return 100;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 70;
        if (name.includes(q)) return 50;
        const extra = [entry.genericName, entry.comment, ...(entry.keywords ?? [])].join(" ").toLowerCase();
        return extra.includes(q) ? 20 : 0;
    }

    function appResult(entry, section) {
        return {
            section,
            title: entry.name,
            subtitle: entry.genericName || "",
            icon: entry.icon || "application-x-executable",
            history: { kind: "app", id: entry.id },
            run: () => entry.execute()
        };
    }

    function fileResult(path, dir, section) {
        const name = path.slice(path.lastIndexOf("/") + 1);
        const parent = path.slice(0, path.lastIndexOf("/")).replace(Quickshell.env("HOME"), "~");
        return {
            section,
            title: name,
            subtitle: parent,
            icon: dir ? "inode-directory" : "text-x-generic",
            history: { kind: dir ? "dir" : "file", path },
            run: () => Files.open(path, dir)
        };
    }

    readonly property var actions: [
        { title: "Finder", words: "finder archivos carpetas files explorador", icon: "system-file-manager", run: () => AppWindows.openFinder("") },
        { title: "Notas", words: "notas notes apuntes", icon: "accessories-text-editor", run: () => AppWindows.openNotes("") },
        { title: "Galería", words: "galeria fotos imagenes videos gallery", icon: "folder-pictures", run: () => AppWindows.openGallery("") },
        { title: "Launchpad", words: "launchpad aplicaciones apps", icon: "view-app-grid", run: () => Panels.toggle("launchpad") },
        { title: "Mission Control", words: "mission control escritorios ventanas", icon: "view-grid", run: () => Panels.toggle("missioncontrol") },
        { title: "Portapapeles", words: "portapapeles clipboard historial", icon: "edit-paste", run: () => Panels.toggle("clipboard") },
        { title: "Captura de pantalla", words: "captura screenshot pantallazo", icon: "applets-screenshooter", run: () => Panels.toggle("screenshot") },
        { title: "Cambiar a modo claro u oscuro", words: "tema apariencia oscuro claro dark light", icon: "preferences-desktop-theme",
          run: () => { Theme.setDark(!Theme.dark); } },
        { title: "Recargar Hyprintosh", words: "reiniciar recargar shell reload", icon: "view-refresh",
          run: () => Quickshell.reload(true) },
        { title: "Cerrar sesión", words: "salir logout cerrar sesion", icon: "system-log-out",
          run: () => Hypr.dispatch("exit") },
        { title: "Reiniciar el equipo", words: "reiniciar reboot", icon: "system-reboot",
          run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { title: "Apagar el equipo", words: "apagar poweroff shutdown", icon: "system-shutdown",
          run: () => Quickshell.execDetached(["systemctl", "poweroff"]) },
        { title: "Borrar historial de Spotlight", words: "historial borrar limpiar history", icon: "edit-clear-history",
          run: () => root.clearHistory() }
    ]

    // Spotlight arranca SmartSearch (indexado automático) aunque no se use "?" todavía.
    Component.onCompleted: SmartSearch.refreshStatus()

    function contentResult(h) {
        const parent = h.path.slice(0, h.path.lastIndexOf("/")).replace(Quickshell.env("HOME"), "~");
        return {
            section: "Contenido de documentos",
            title: h.name,
            // Fragmento en texto plano: la ventana muestra subtitle; el resaltado HTML queda en h.snippetHtml.
            subtitle: (h.snippet ? h.snippet + "  ·  " : "") + parent,
            icon: "text-x-generic",
            history: { kind: "file", path: h.path },
            run: () => Files.open(h.path, false)
        };
    }

    readonly property var results: {
        const q = query.trim().toLowerCase();
        if (contentMode) {
            if (!SmartSearch.config.enabled)
                return [{ section: "Contenido de documentos", title: "La búsqueda por contenido está desactivada", subtitle: "Actívala en Ajustes > Búsqueda", icon: "dialog-information", run: () => {} }];
            return SmartSearch.hits.map(contentResult);
        }
        const apps = DesktopEntries.applications.values.filter(e => !e.noDisplay);
        const out = [];

        if (q === "") {
            for (const h of Settings.options.spotlightHistory) {
                if (h.kind === "app") {
                    const e = DesktopEntries.byId(h.id);
                    if (e) out.push(appResult(e, "Recientes"));
                } else if (h.path) {
                    out.push(fileResult(h.path, h.kind === "dir", "Recientes"));
                }
            }
            return out;
        }

        const value = Calc.evaluate(query);
        if (value !== null) {
            const text = Number(value.toPrecision(12)).toString();
            out.push({ section: "Cálculo", title: "= " + text, subtitle: "Intro para copiar", icon: "accessories-calculator",
                       run: () => Quickshell.execDetached(["wl-copy", text]) });
        }

        const found = apps.map(e => ({ e, s: score(e, q) })).filter(x => x.s > 0)
            .sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name)).slice(0, 12);
        for (const x of found) {
            const isSetting = (x.e.categories ?? []).includes("Settings");
            out.push(appResult(x.e, isSetting ? "Ajustes" : "Aplicaciones"));
        }

        for (const a of actions) {
            if ((a.title + " " + a.words).toLowerCase().includes(q))
                out.push({ section: "Acciones", title: a.title, subtitle: "", icon: a.icon, run: a.run });
        }

        for (const f of fileHits.filter(f => f.dir))
            out.push(fileResult(f.path, true, "Carpetas"));
        for (const f of fileHits.filter(f => !f.dir))
            out.push(fileResult(f.path, false, "Archivos"));

        return out;
    }
}
