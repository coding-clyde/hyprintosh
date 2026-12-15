//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.modules.bar
import qs.modules.dock
import qs.modules.spotlight
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    Variants {
        model: Quickshell.screens
        Dock {}
    }

    Variants {
        model: Quickshell.screens
        SpotlightWindow {}
    }

    IpcHandler {
        target: "spotlight"

        function toggle(): void { Spotlight.toggle(); }
        function close(): void { Spotlight.close(); }
    }

    IpcHandler {
        target: "theme"

        function toggle(): void {
            Settings.options.darkMode = !Settings.options.darkMode;
        }
    }

    Component.onCompleted: console.info("[hyprintosh] shell iniciada")
}
