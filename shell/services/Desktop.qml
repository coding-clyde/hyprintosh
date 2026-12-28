pragma Singleton

import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import QtQuick

// Carpeta Escritorio real: lista sus archivos y opera sobre ellos. No hay iconos inventados.
Singleton {
    id: root

    property string dir: ""
    property var entries: []          // [{ name, path, isDir, suffix }]
    property string renaming: ""      // nombre del icono que se está renombrando
    property string pendingRename: "" // carpeta recién creada que pasará a modo renombrar

    function open(e) { Files.open(e.path, e.isDir) }
    function trash(e) { Files.trash([e.path]) }

    function refresh() {
        const f = files.folder;
        files.folder = "";
        files.folder = f;
    }

    function newFolder() {
        const taken = entries.map(e => e.name);
        let name = "carpeta sin título", n = 2;
        while (taken.includes(name))
            name = "carpeta sin título " + n++;
        Quickshell.execDetached(["mkdir", "--", dir + "/" + name]);
        pendingRename = name;
    }

    function rename(e, newName) {
        renaming = "";
        newName = newName.trim();
        // Si el nombre ya existe no se renombra, y el icono conserva su posición.
        if (newName === "" || newName === e.name || newName.includes("/") || entries.some(x => x.name === newName))
            return;
        Quickshell.execDetached(["mv", "-n", "-T", "--", e.path, dir + "/" + newName]);
        const p = Object.assign({}, Settings.options.desktopPositions);
        if (p[e.name]) {
            p[newName] = p[e.name];
            delete p[e.name];
            Settings.options.desktopPositions = p;
        }
    }

    function copyIn(paths) {
        Files.copyIn(paths, dir);
    }

    function setPosition(name, c, r) {
        const p = Object.assign({}, Settings.options.desktopPositions);
        p[name] = { c: c, r: r };
        Settings.options.desktopPositions = p;
    }

    function resetPositions() { Settings.options.desktopPositions = ({}) }

    // Asigna celda (columna desde la derecha, fila desde arriba) a cada icono.
    function layout(rows) {
        const pos = Settings.options.desktopPositions, used = {}, out = {};
        const key = (c, r) => c + "," + r;
        rows = Math.max(1, rows);
        for (const e of entries) {
            const p = pos[e.name];
            if (p && p.r < rows && !used[key(p.c, p.r)]) {
                out[e.name] = p;
                used[key(p.c, p.r)] = true;
            }
        }
        let c = 0, r = 0;
        for (const e of entries) {
            if (out[e.name])
                continue;
            while (used[key(c, r)]) {
                if (++r >= rows) { r = 0; c++; }
            }
            out[e.name] = { c: c, r: r };
            used[key(c, r)] = true;
        }
        return out;
    }

    function rebuild() {
        const out = [];
        for (let i = 0; i < files.count; i++) {
            out.push({
                name: files.get(i, "fileName"),
                path: files.get(i, "filePath"),
                isDir: files.get(i, "fileIsDir"),
                suffix: String(files.get(i, "fileSuffix") || "").toLowerCase()
            });
        }
        entries = out;
        if (pendingRename !== "" && out.some(e => e.name === pendingRename)) {
            renaming = pendingRename;
            pendingRename = "";
        }
    }

    // XDG_DESKTOP_DIR; si no está definido, ~/Desktop (se crea si falta).
    Process {
        running: true
        command: ["sh", "-c", `
            d=$(xdg-user-dir DESKTOP 2>/dev/null)
            if [ -z "$d" ] || [ "$d" = "$HOME" ]; then d="$HOME/Desktop"; fi
            mkdir -p "$d" && echo "$d"`]
        stdout: StdioCollector {
            onStreamFinished: root.dir = text.trim()
        }
    }

    FolderListModel {
        id: files
        folder: root.dir !== "" ? "file://" + root.dir : ""
        showDirs: true
        showFiles: true
        showHidden: false
        showDirsFirst: true
        sortField: Settings.options.desktopSort === "kind" ? FolderListModel.Type
                 : Settings.options.desktopSort === "date" ? FolderListModel.Time : FolderListModel.Name
        sortReversed: Settings.options.desktopSort === "date"
        onCountChanged: root.rebuild()
        onStatusChanged: root.rebuild()
    }

    Connections {
        target: files
        function onModelReset() { root.rebuild() }
    }
}
