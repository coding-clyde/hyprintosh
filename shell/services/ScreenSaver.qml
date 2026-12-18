pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Salvapantallas: se activa tras N minutos sin actividad (IdleMonitor de Wayland) o con show() / IPC.
// Nunca actúa con un modo activo (juego o presentación). Configuración: ~/.config/hyprintosh/screensaver.json
Singleton {
    id: root

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
                                         + "/hyprintosh/screensaver.json"
    property alias config: adapter
    property bool active: false
    property string notice: ""          // último aviso para Ajustes (carpeta vacía, falta hyprlock...)
    property var photos: []              // rutas de imagen barajadas (estilo fotos)

    readonly property string photosFolder: {
        const f = adapter.photosFolder !== "" ? adapter.photosFolder : (Files.userDirs.pictures || Files.home + "/Pictures");
        return f.replace(/^~(?=\/|$)/, Files.home);
    }

    // Mostrar el salvapantallas (por inactividad, IPC o vista previa). Sin efecto con un modo activo.
    function show() {
        if (active) return;
        if (GameMode.mode !== "off") {
            notice = "No se activa con el modo " + (GameMode.mode === "game" ? "juego" : "presentación") + ".";
            return;
        }
        notice = "";
        if (adapter.style === "photos") loadPhotos();
        active = true;
    }

    // Cierra el salvapantallas (cualquier tecla, clic o movimiento). Si está marcado, bloquea la sesión.
    function hide() {
        if (!active) return;
        active = false;
        if (adapter.lockOnExit) lock();
    }

    function lock() {
        // hyprlock es opcional: si falta, se avisa en vez de fallar en silencio.
        Quickshell.execDetached(["sh", "-c",
            "if command -v hyprlock >/dev/null 2>&1; then exec hyprlock; " +
            "elif command -v notify-send >/dev/null 2>&1; then notify-send Hyprintosh 'Falta hyprlock: no se puede bloquear la sesión'; fi"]);
    }

    function loadPhotos() {
        photosProc.running = false;
        photosProc.command = ["find", "-L", root.photosFolder, "-maxdepth", "4", "-type", "f", "(",
            "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"];
        photosProc.running = true;
    }

    // Mientras el salvapantallas está abierto no se vigila la inactividad; al cerrarlo, el conteo empieza de nuevo.
    IdleMonitor {
        id: idle
        enabled: adapter.enabled && GameMode.mode === "off" && !root.active
        timeout: Math.max(1, adapter.minutes) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) root.show()
    }

    // Un modo activo (juego o presentación) cierra el salvapantallas sin bloquear.
    Connections {
        target: GameMode
        function onModeChanged() {
            if (GameMode.mode !== "off" && root.active) {
                root.active = false;
                root.notice = "Cerrado al activar el modo " + (GameMode.mode === "game" ? "juego" : "presentación") + ".";
            }
        }
    }

    Process {
        id: photosProc
        stderr: StdioCollector {}
        stdout: StdioCollector {
            onStreamFinished: {
                const list = text.split("\n").filter(l => l !== "");
                // Barajado (Fisher-Yates) limitado a 400 imágenes para no saturar la memoria.
                for (let i = list.length - 1; i > 0; i--) {
                    const j = Math.floor(Math.random() * (i + 1));
                    const t = list[i]; list[i] = list[j]; list[j] = t;
                }
                root.photos = list.slice(0, 400).map(p => Files.toUrl(p));
                root.notice = list.length === 0 ? "No hay fotos en " + root.photosFolder + "; se muestra el reloj." : "";
            }
        }
    }

    FileView {
        id: file
        path: root.configPath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            else
                console.warn("[hyprintosh] salvapantallas: configuración ilegible:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property bool enabled: true
            property int minutes: 10
            property string style: "clock"       // clock | photos | aurora
            property string photosFolder: ""     // vacío = carpeta Imágenes
            property bool lockOnExit: false
        }
    }
}
