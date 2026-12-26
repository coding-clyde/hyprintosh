//@ pragma UseQApplication
//@ pragma IconTheme WhiteSur
import Quickshell
import Quickshell.Io
import QtQuick
import qs.modules.bar
import qs.modules.activity
import qs.modules.brightness
import qs.modules.calendar
import qs.modules.clipboard
import qs.modules.launchpad
import qs.modules.notifications
import qs.modules.overview
import qs.modules.screenshot
import qs.modules.session
import qs.modules.stage
import qs.modules.controlcenter
import qs.modules.desktop
import qs.modules.finder
import qs.modules.gallery
import qs.modules.notes
import qs.modules.shortcuts
import qs.modules.calculator
import qs.modules.clock
import qs.modules.emoji
import qs.modules.fonts
import qs.modules.disks
import qs.modules.wallpapers
import qs.modules.pdf
import qs.modules.quicklook
import qs.modules.alert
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
    FinderWindow {}
    GalleryWindow {}
    PdfWindow {}
    ActivityWindow {}
    NotesWindow {}
    ShortcutsWindow {}

    // Esquinas activas (modules/desktop/CornerWindow.qml): cuatro por pantalla.
    Variants { model: Quickshell.screens; CornerWindow { corner: "tl" } }
    Variants { model: Quickshell.screens; CornerWindow { corner: "tr" } }
    Variants { model: Quickshell.screens; CornerWindow { corner: "bl" } }
    Variants { model: Quickshell.screens; CornerWindow { corner: "br" } }
    CalculatorWindow {}
    ClockWindow {}
    EmojiWindow {}
    FontsWindow {}
    DisksWindow {}
    WallpaperManagerWindow {}
    QuickLook {}

    Variants { model: Quickshell.screens; DimOverlay {} }
    Variants { model: Quickshell.screens; StageStrip {} }

    // Paneles de una sola instancia por monitor.
    Variants { model: Quickshell.screens; NotificationBanners {} }
    Variants { model: Quickshell.screens; NotificationCenter {} }
    Variants { model: Quickshell.screens; CalendarPopup {} }
    Variants { model: Quickshell.screens; ClipboardPanel {} }
    Variants { model: Quickshell.screens; ScreenshotBar {} }
    Variants { model: Quickshell.screens; SessionMenu {} }
    Variants { model: Quickshell.screens; AlertWindow {} }
    Variants { model: Quickshell.screens; LaunchpadWindow {} }
    Variants { model: Quickshell.screens; MissionControl {} }
    Variants { model: Quickshell.screens; WindowSwitcher {} }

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
        // No llamarla "show": con Quickshell choca con el subcomando "ipc show" y el atajo no abre nada.
        function open(file: string): void { SettingsApp.show(file); }
    }

    IpcHandler {
        target: "snap"

        function window(name: string): void { Snap.snap(name); }
    }

    IpcHandler {
        target: "mode"

        function set(name: string): void { GameMode.set(name); }
        function toggle(name: string): void { GameMode.toggle(name); }
    }

    IpcHandler {
        target: "profile"

        function apply(name: string): void { Profiles.apply(name); }
        function save(name: string): void { Profiles.save(name); }
    }

    IpcHandler {
        target: "activity"

        function toggle(): void { ActivityMonitor.toggle(); }
    }

    IpcHandler {
        target: "shortcuts"

        function run(id: string): void { Workflows.runById(id); }
        function open(): void { AppWindows.openShortcuts(); }
    }

    IpcHandler {
        target: "stage"

        function toggle(): void { Stage.toggle(); }
    }

    IpcHandler {
        target: "apps"

        function finder(): void { AppWindows.openFinder(""); }
        function gallery(): void { AppWindows.openGallery(""); }
        function notes(): void { AppWindows.openNotes(); }
        function shortcuts(): void { AppWindows.openShortcuts(); }
        function calc(): void { AppWindows.calcOpen = true; }
        function clock(): void { AppWindows.clockOpen = true; }
        function emoji(): void { AppWindows.emojiOpen = true; }
        function fonts(): void { AppWindows.fontsOpen = true; }
        function disks(): void { AppWindows.disksOpen = true; }
        function wallpapers(): void { AppWindows.wallpapersOpen = true; }
        function pdf(path: string): void { AppWindows.openPdf(path); }
        function open(path: string): void { Files.open(path, false); }
    }

    IpcHandler {
        target: "panel"

        function toggle(name: string): void { Panels.toggle(name); }
        function close(): void { Panels.close(); }
    }

    IpcHandler {
        target: "windowswitcher"

        function next(): void { Switcher.next(); }
        function previous(): void { Switcher.previous(); }
    }

    IpcHandler {
        target: "audio"

        function volumeUp(): void { Audio.volumeStep(0.05); }
        function volumeDown(): void { Audio.volumeStep(-0.05); }
        function mute(): void { Audio.toggleMute(); }
        function micMute(): void { Audio.toggleMicMute(); }
    }

    IpcHandler {
        target: "brightness"

        function up(): void { Brightness.step(true); }
        function down(): void { Brightness.step(false); }
    }

    IpcHandler {
        target: "media"

        function toggle(): void { Media.toggle(); }
        function pause(): void { Media.pause(); }
        function next(): void { Media.next(); }
        function previous(): void { Media.previous(); }
    }

    IpcHandler {
        target: "screenshot"

        function capture(mode: string): void { Screenshot.capture(mode); }
    }

    IpcHandler {
        target: "session"

        function lock(): void { Quickshell.execDetached(["hyprlock"]); }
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
