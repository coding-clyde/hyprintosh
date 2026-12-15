//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.modules.bar
import qs.modules.controlcenter
import qs.modules.desktop
import qs.modules.dock
import qs.modules.settings
import qs.modules.spotlight
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens
        DesktopWindow {}
    }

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

    SettingsWindow {}

    Variants {
        model: Quickshell.screens
        ControlCenterWindow {}
    }

    IpcHandler {
        target: "controlcenter"

        function toggle(): void { ControlCenter.toggle(); }
        function close(): void { ControlCenter.close(); }
    }

    IpcHandler {
        target: "settings"

        function toggle(): void { SettingsApp.toggle(); }
    }

    IpcHandler {
        target: "spotlight"

        function toggle(): void { Spotlight.toggle(); }
        function close(): void { Spotlight.close(); }
    }

    IpcHandler {
        target: "theme"

        function toggle(): void {
            Theme.setDark(!Theme.dark);
        }
    }

    Component.onCompleted: console.info("[hyprintosh] shell iniciada")
}
