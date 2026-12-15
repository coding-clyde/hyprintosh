pragma Singleton

import Quickshell
import QtQuick

Singleton {
    readonly property bool dark: Settings.options.darkMode

    readonly property color glass: dark ? "#a61e1e22" : "#b8f6f6f8"
    readonly property color glassBorder: dark ? "#26ffffff" : "#1f000000"
    readonly property color highlight: dark ? "#1fffffff" : "#80ffffff"
    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color textSecondary: dark ? "#a1a1a6" : "#6e6e73"
    readonly property color accent: dark ? "#0a84ff" : "#007aff"

    readonly property var fontFamilies: [Settings.options.fontFamily, "SF Pro Text", "Inter", "Noto Sans"]
    readonly property int fontSize: 13
    readonly property int radius: 14
    readonly property int spacing: 14
    readonly property int animationMs: 220
}
