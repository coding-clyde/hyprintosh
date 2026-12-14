//@ pragma UseQApplication
import Quickshell
import QtQuick
import qs.modules.bar

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    Component.onCompleted: console.info("[hyprintosh] shell iniciada")
}
