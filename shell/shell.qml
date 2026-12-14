//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.modules.bar
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    IpcHandler {
        target: "theme"

        function toggle(): void {
            Settings.options.darkMode = !Settings.options.darkMode;
        }
    }

    Component.onCompleted: console.info("[hyprintosh] shell iniciada")
}
