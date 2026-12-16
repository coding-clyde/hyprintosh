pragma Singleton

import Quickshell
import QtQuick

// Estado del selector de ventanas (Alt+Tab). Se confirma al soltar Alt/Super, Intro o clic.
Singleton {
    id: root

    property bool open: false
    property int index: 0
    property var items: []

    function next() { step(1) }
    function previous() { step(-1) }

    function step(delta) {
        if (!open) {
            Windows.refresh();
            items = Windows.list.slice();
            if (items.length === 0) return;
            Panels.close();
            Spotlight.close();
            ControlCenter.close();
            // La primera ventana de la lista es la actual: Tab salta a la anterior.
            index = items.length > 1 ? (delta > 0 ? 1 : items.length - 1) : 0;
            open = true;
            return;
        }
        index = (index + delta + items.length) % items.length;
    }

    function confirm() {
        if (open && items[index]) Windows.activate(items[index]);
        open = false;
    }

    function cancel() { open = false }
}
