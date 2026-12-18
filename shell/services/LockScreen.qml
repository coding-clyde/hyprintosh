pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
import "../modules/lock/lock.js" as L

// Bloqueo de pantalla. Por defecto sigue usando hyprlock. Con "custom" activado en
// ~/.config/hyprintosh/lock.json, dibuja su propia pantalla con ext-session-lock (WlSessionLock)
// y valida la contraseña con PAM. Ver docs/bloqueo.md (recuperación si la shell se cuelga).
Singleton {
    id: root

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
                                         + "/hyprintosh/lock.json"
    property alias config: adapter
    property bool locked: false          // bloqueo propio activo
    property bool testing: false         // modo prueba: se desbloquea solo
    property var attempts: L.newState()
    property int tick: 0                 // avanza cada segundo mientras hay bloqueo, para refrescar esperas
    property string notice: ""           // aviso para Ajustes (falta hyprlock, etc.)
    property string pending: ""          // contraseña en curso: solo en memoria, se borra al terminar PAM

    readonly property bool lockedOut: L.isLocked(attempts, Date.now() + tick * 0)
    readonly property string message: pamText !== "" ? pamText : L.message(attempts, Date.now() + tick * 0)
    property string pamText: ""

    signal attemptFailed()

    FileView {
        path: root.configPath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            else
                console.warn("[hyprintosh] lock.json ilegible:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property bool custom: false     // false = hyprlock (por defecto)
        }
    }

    // Bloquea con el método elegido en Ajustes. Sin bloqueo propio, lanza hyprlock.
    function lock(): void {
        if (locked)
            return;
        if (!adapter.custom) {
            if (System.tools["hyprlock"] === true) {
                Quickshell.execDetached(["hyprlock"]);
                return;
            }
            notice = "Falta hyprlock (sudo pacman -S hyprlock). Se usa el bloqueo propio.";
        }
        begin(false);
    }

    // Modo prueba: bloquea 10 s con el bloqueo propio y se desbloquea solo.
    function startTest(): void {
        if (!locked)
            begin(true);
    }

    function begin(test: bool): void {
        notice = "";
        pamText = "";
        testing = test;
        locked = true;
        if (test)
            testTimer.restart();
    }

    function unlock(): void {
        if (!locked)
            return;
        testTimer.stop();
        if (pam.active)
            pam.abort();
        pending = "";
        pamText = "";
        locked = false;
        testing = false;
    }

    // Llamado por LockSurface al pulsar Intro. La contraseña no se guarda fuera de esta llamada.
    function submit(password: string): void {
        if (!locked || pam.active || lockedOut || password === "")
            return;
        pending = password;
        pamText = "";
        if (!pam.start()) {
            pending = "";
            notice = "No se pudo iniciar la verificación (PAM).";
        }
    }

    Timer { id: testTimer; interval: 10000; onTriggered: root.unlock() }
    Timer { interval: 1000; running: root.locked; repeat: true; onTriggered: root.tick++ }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (pam.responseRequired) {
                pam.respond(root.pending);
            } else if (pam.message !== "") {
                root.pamText = pam.message;
            }
        }
        onCompleted: result => {
            root.pending = "";
            if (result === PamResult.Success) {
                root.attempts = L.onSuccess();
                root.unlock();
            } else {
                root.attempts = L.onFail(root.attempts, Date.now());
                root.pamText = "";
                root.attemptFailed();
            }
        }
        onError: error => {
            root.pending = "";
            root.pamText = "Error al verificar la contraseña.";
        }
    }

    WlSessionLock {
        id: session
        locked: root.locked

        WlSessionLockSurface {
            id: surf
            color: "black"
            LockSurface {
                anchors.fill: parent
                screenName: surf.screen ? surf.screen.name : ""
            }
        }
    }
}
