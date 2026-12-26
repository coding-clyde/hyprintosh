pragma Singleton

import Quickshell
import QtQuick
import qs.services

// Confirmaciones al estilo macOS para acciones sin vuelta atrás. Solo hay una a la vez
// y la dibuja modules/alert. Todos los accesos (menú, Dock, Finder, Spotlight) pasan por aquí.
Singleton {
    id: root

    property var current: null      // { title, message(segundos), accept, run, countdown }
    property int remaining: 0       // segundos hasta aceptar sola (0 = sin cuenta atrás)

    function ask(alert) {
        remaining = alert.countdown ?? 0;
        current = alert;
    }

    function accept() {
        const a = current;
        current = null;
        if (a) a.run();
    }

    function cancel() { current = null }

    // Igual que en macOS, apagar, reiniciar y salir se ejecutan solos pasado un minuto.
    function session(title, verb, accept, run) {
        ask({
            title: title,
            message: s => "Si no haces nada, " + verb + " automáticamente dentro de " + s + (s === 1 ? " segundo." : " segundos."),
            accept: accept,
            run: run,
            countdown: 60
        });
    }

    function restart() {
        session("¿Seguro que quieres reiniciar el equipo ahora?", "el equipo se reiniciará", "Reiniciar",
                () => Quickshell.execDetached(["systemctl", "reboot"]));
    }

    function shutdown() {
        session("¿Seguro que quieres apagar el equipo ahora?", "el equipo se apagará", "Apagar",
                () => Quickshell.execDetached(["systemctl", "poweroff"]));
    }

    function logout() {
        session("¿Seguro que quieres salir y cerrar la sesión ahora?", "la sesión se cerrará", "Cerrar sesión",
                () => Hypr.dispatch("exit"));
    }

    function emptyTrash() {
        ask({
            title: "¿Seguro que quieres borrar para siempre lo que hay en la papelera?",
            message: () => "No podrás deshacer esta acción.",
            accept: "Vaciar papelera",
            run: () => Files.emptyTrash()
        });
    }

    function deleteForever(paths) {
        const items = paths.slice();
        const what = items.length === 1 ? "“" + items[0].split("/").pop() + "”" : "estos " + items.length + " elementos";
        ask({
            title: "¿Seguro que quieres eliminar " + what + " para siempre?",
            message: () => "No podrás deshacer esta acción.",
            accept: "Eliminar",
            run: () => items.forEach(p => Files.deleteForever(p))
        });
    }

    // Por cuenta de pasos, no por reloj: si el equipo se suspende, la cuenta se detiene.
    Timer {
        interval: 1000
        repeat: true
        running: root.current !== null && !!root.current.countdown
        onTriggered: {
            root.remaining -= 1;
            if (root.remaining <= 0)
                root.accept();
        }
    }
}
