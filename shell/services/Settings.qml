pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    readonly property alias options: adapter

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
              + "/hyprintosh/settings.json"
        // Escritura en el momento (son unos pocos KB). En segundo plano, cambiar dos ajustes
        // seguidos deshacía uno: la escritura anterior se releía encima del valor nuevo.
        blockWrites: true
        // Carga antes de que nadie lea: lo que mira un ajuste al arrancar ve el guardado.
        Component.onCompleted: waitForJob()
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            else
                console.warn("[hyprintosh] ajustes ilegibles:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter
            property bool darkMode: true
            property bool liquidGlass: true
            property bool performanceMode: false
            property string accentName: "blue"
            property var profiles: ({})
            property string activeProfile: ""
            property bool dnd: false
            property var widgetsOn: ({ clock: false, calendar: false, media: false, system: false })
            property var widgetPositions: ({})
            property bool stageManager: false
            property real softwareBrightness: 1
            property bool brightnessSoftware: false
            property bool clipboardHistory: true
            property string wallpaper: ""
            property string wallpaperMode: "fill"
            property string wallpaperFolder: ""
            property var wallpaperTargets: ({})          // destino -> archivo (monitor, morning, afternoon, night, light, dark)
            property bool wallpaperSchedule: false
            property bool wallpaperSyncTheme: false
            property bool autoThemeByTime: false
            property string wallpaperVideo: ""
            property bool wallpaperVideoOn: false
            property bool wallpaperVideoOnBattery: false
            property bool desktopIcons: true
            property int desktopIconSize: 64
            property string desktopSort: "name"
            property var desktopPositions: ({})
            property int nightLightTemp: 4000
            property var spotlightHistory: []
            property int dockSize: 52
            property real dockZoom: 1.6
            property string dockPosition: "bottom"
            property bool dockAutoHide: false
            property bool dockInit: false
            property var dockPinned: []
            property bool dockShowMinimized: true
            property string fetchModules: "title,os,host,kernel,uptime,packages,shell,display,de,wm,terminal,cpu,gpu,memory"
            property string fetchCustom: ""
            property string fontFamily: "Inter"
            property int barHeight: 30
            property real glassTransparency: 0    // 0 = por defecto; positivo más transparente, negativo más tintado (±0.45)
            property string clockFormat: "ddd d MMM  HH:mm"
            property bool clockSeconds: false
            property bool batteryPercent: true
            property bool reduceMotion: false
            property int notesFontSize: 14
            property bool notifyBanners: true
            property int notifyTimeout: 6
            property string screenshotDir: ""
            property bool reduceTransparency: false
            property bool highContrast: false
            property string kbLayout: ""          // vacío = la distribución que ya tiene Hyprland
            property int kbRepeatRate: 35
            property int kbRepeatDelay: 300
            property real mouseSensitivity: 0
            property bool mouseNaturalScroll: false
            property bool touchNaturalScroll: true
            property var workflows: []          // atajos de la app Atajos (services/Workflows.qml)
            property var hotCorners: ({ tl: "", tr: "", bl: "", br: "" })   // acción por esquina (services/CornerActions.qml)
            property int autoLockMinutes: 0     // 0 = nunca (hypridle)
        }
    }
}
