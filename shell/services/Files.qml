pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "files.js" as F

// Operaciones reales sobre archivos, compartidas por Finder, Escritorio, Spotlight y Galería.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    // La app Finder usa el icono de Dolphin del tema instalado.
    readonly property string appIcon: DesktopEntries.byId("org.kde.dolphin")?.icon || "org.kde.dolphin"
    readonly property string trashDir: (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/Trash/files"
    property var userDirs: ({})        // desktop, documents, downloads, music, pictures, videos
    // Las carpetas del usuario en su idioma (~/Imágenes, ~/Documentos…).
    readonly property string picturesDir: userDirs.pictures || home + "/Pictures"
    readonly property string documentsDir: userDirs.documents || home + "/Documents"
    property var clip: ({ paths: [], cut: false })
    signal operated()      // se ha pedido mover, borrar o renombrar algo

    readonly property var places: [
        { name: "Inicio", path: home, icon: "user-home" },
        { name: "Escritorio", path: userDirs.desktop || home + "/Desktop", icon: "user-desktop" },
        { name: "Documentos", path: userDirs.documents || home + "/Documents", icon: "folder-documents" },
        { name: "Descargas", path: userDirs.downloads || home + "/Downloads", icon: "folder-download" },
        { name: "Imágenes", path: userDirs.pictures || home + "/Pictures", icon: "folder-pictures" },
        { name: "Vídeos", path: userDirs.videos || home + "/Videos", icon: "folder-videos" },
        { name: "Música", path: userDirs.music || home + "/Music", icon: "folder-music" }
    ]

    function kind(name, isDir) { return F.kind(name, isDir) }
    function iconFor(k) { return F.iconFor(k) }
    function kindLabel(e) { return F.kindLabel(e.name, e.kind) }
    function humanSize(n) { return F.humanSize(n) }
    function baseName(p) { return F.baseName(p) }
    function dirName(p) { return F.dirName(p) }
    function toUrl(p) { return F.toUrl(p) }
    function fromUrl(u) { return F.fromUrl(u) }
    // Rutas escritas a mano: "~" o "~/..." son la carpeta personal.
    function expandHome(p) { return p.trim().replace(/^~(?=\/|$)/, home) }
    function freeName(base, taken) { return F.freeName(base, taken) }

    // Abre con la aplicación integrada si existe; si no, con la predeterminada del sistema.
    function open(path, isDir) {
        const k = F.kind(F.baseName(path), isDir);
        if (k === "dir") AppWindows.openFinder(path);
        else if (k === "image" || k === "video") AppWindows.openGallery(path);
        else if (k === "pdf" || k === "doc") AppWindows.openPdf(path);
        else if (k === "text" && path.endsWith(".md") && path.includes("/Notas/")) AppWindows.openNotes(path);
        else Quickshell.execDetached(["xdg-open", path]);
    }

    function trash(paths) {
        if (paths.length === 0) return;
        Quickshell.execDetached(["gio", "trash", "--"].concat(paths));
        operated();
    }

    function rename(path, newName) {
        newName = newName.trim();
        if (newName === "" || newName === F.baseName(path) || newName.includes("/")) return false;
        // -T: si ya hay una carpeta con ese nombre, no se mete el archivo dentro de ella.
        Quickshell.execDetached(["mv", "-n", "-T", "--", path, F.dirName(path) + "/" + newName]);
        operated();
        return true;
    }

    function mkdir(dir, base) {
        Quickshell.execDetached(["mkdir", "--", dir + "/" + base]);
    }

    // Portapapeles de archivos: interno (copiar/cortar/pegar) y, si hay wl-copy, también del sistema.
    function copy(paths, cut) {
        clip = { paths: paths, cut: !!cut };
        if (System.tools["wl-copy"] === true && paths.length > 0)
            Quickshell.execDetached(["sh", "-c", 'printf "%s\\r\\n" "$@" | wl-copy -t text/uri-list', "sh"]
                .concat(paths.map(p => F.toUrl(p))));
    }

    function paste(dir) {
        if (clip.paths.length === 0) return;
        transfer(clip.cut ? "move" : "copy", dir, clip.paths);
        if (clip.cut) clip = { paths: [], cut: false };
    }

    function copyIn(paths, dir) {
        if (paths.length > 0) transfer("copy", dir, paths);
    }
    function transfer(mode, dir, paths) {
        Quickshell.execDetached(["sh", fromUrl(Qt.resolvedUrl("transfer.sh")), mode, dir].concat(paths));
        operated();
    }

    // "gio trash --empty" necesita gvfs; sin él se vacía a mano la papelera del usuario.
    function emptyTrash() {
        Quickshell.execDetached(["sh", "-c",
            'gio trash --empty 2>/dev/null || { [ -d "$1" ] && find "$1" "${1%files}info" -mindepth 1 -delete; }',
            "sh", trashDir]);
        operated();
    }

    // Devuelve un archivo de la papelera a su ruta original (leída del .trashinfo).
    function restore(path) {
        Quickshell.execDetached(["python3", "-c", `
import os, shutil, sys, urllib.parse
f = sys.argv[1]
info = os.path.join(sys.argv[2], os.path.basename(f) + ".trashinfo")
dest = None
for line in open(info):
    if line.startswith("Path="):
        dest = urllib.parse.unquote(line[5:].strip())
if dest:
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    # Si ya hay algo en la ruta original, se restaura al lado sin pisarlo.
    stem, ext = os.path.splitext(dest)
    if os.path.isdir(f):
        stem, ext = dest, ""
    n = 2
    while os.path.lexists(dest):
        dest = stem + " " + str(n) + ext
        n += 1
    shutil.move(f, dest)
    os.remove(info)`, path, trashDir.replace(/files$/, "info")]);
        operated();
    }

    function deleteForever(path) {
        const info = path.startsWith(trashDir + "/")
            ? trashDir.replace(/files$/, "info") + "/" + path.split("/").pop() + ".trashinfo" : "";
        Quickshell.execDetached(["sh", "-c", 'rm -rf -- "$1" && { [ -z "$2" ] || rm -f -- "$2"; }', "sh", path, info]);
        operated();
    }

    // Enviar a un dispositivo de KDE Connect
    function share(deviceId, path) { Quickshell.execDetached(["kdeconnect-cli", "-d", deviceId, "--share", path]) }

    Component.onCompleted: {
        dirs.running = true;
        // La papelera se crea de entrada: el Finder no puede vigilar una carpeta que aún no existe.
        Quickshell.execDetached(["sh", "-c", 'umask 077; mkdir -p -- "$1" "${1%files}info"', "sh", trashDir]);
    }

    Process {
        id: dirs
        command: ["sh", "-c", "for d in DESKTOP DOCUMENTS DOWNLOAD MUSIC PICTURES VIDEOS; do echo \"$d=$(xdg-user-dir $d 2>/dev/null)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {}, keys = { DESKTOP: "desktop", DOCUMENTS: "documents", DOWNLOAD: "downloads", MUSIC: "music", PICTURES: "pictures", VIDEOS: "videos" };
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    // xdg-user-dir devuelve la carpeta personal cuando no hay una definida.
                    const dir = line.slice(i + 1);
                    if (i > 0 && dir !== "" && dir !== root.home) m[keys[line.slice(0, i)]] = dir;
                }
                root.userDirs = m;
            }
        }
    }
}
