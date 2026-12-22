pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// Servidor de notificaciones (org.freedesktop.Notifications). Solo puede haber uno en el sistema:
// si Noctalia, mako o dunst están activos, cierra primero esos.
Singleton {
    id: root

    property var popups: []          // notificaciones con banner visible
    property var arrival: ({})       // id -> hora de llegada
    readonly property var history: server.trackedNotifications.values.slice().reverse()
    readonly property int count: server.trackedNotifications.values.length

    function removePopup(n) { popups = popups.filter(p => p !== n) }

    function dismiss(n) {
        removePopup(n);
        n.dismiss();
    }

    function clearAll() {
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
        popups = [];
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            // Si la app retira el aviso, su banner desaparece también.
            n.closed.connect(() => root.removePopup(n));
            const times = Object.assign({}, root.arrival);
            times[n.id] = new Date();
            root.arrival = times;
            // Con No molestar el aviso queda en el historial pero no muestra banner.
            if (!Settings.options.dnd && Settings.options.notifyBanners)
                root.popups = root.popups.concat([n]);
        }
    }
}
