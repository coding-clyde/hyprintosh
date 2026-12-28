import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.modules.widgets
import qs.services

// Capa de fondo: fondo de pantalla en todos los monitores e iconos del Escritorio en el principal.
PanelWindow {
    id: win
    property var modelData
    screen: modelData

    readonly property bool primary: Quickshell.screens.length > 0 && Quickshell.screens[0] === modelData
    property string selected: ""

    // El nombre no empieza por "hyprintosh-": así la regla de desenfoque no se aplica a esta capa.
    WlrLayershell.namespace: "hyprintosh_desktop"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: Desktop.renaming !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: Wallpapers.animated ? "transparent" : (Theme.dark ? "#1b1b1f" : "#d9d9de")

    function fillMode(mode) {
        switch (mode) {
        case "fit": return Image.PreserveAspectFit;
        case "stretch": return Image.Stretch;
        case "center": return Image.Pad;
        case "tile": return Image.Tile;
        default: return Image.PreserveAspectCrop;
        }
    }

    function showMenu(sx, sy, entries) {
        menuPoint.x = sx;
        menuPoint.y = sy;
        menu.entries = entries;
        menu.open = true;
    }

    function backgroundMenu() {
        const size = Settings.options.desktopIconSize, sort = Settings.options.desktopSort;
        const mark = (on, text) => (on ? "✓ " : "    ") + text;
        const sortBy = key => () => { Settings.options.desktopSort = key; Desktop.resetPositions(); };
        return [
            { text: "Nueva carpeta", action: () => Desktop.newFolder() },
            { text: "Actualizar", action: () => Desktop.refresh() },
            { separator: true },
            { text: mark(size === 48, "Iconos pequeños"), action: () => { Settings.options.desktopIconSize = 48; } },
            { text: mark(size === 64, "Iconos medianos"), action: () => { Settings.options.desktopIconSize = 64; } },
            { text: mark(size === 96, "Iconos grandes"), action: () => { Settings.options.desktopIconSize = 96; } },
            { separator: true },
            { text: mark(sort === "name", "Ordenar por nombre"), action: sortBy("name") },
            { text: mark(sort === "kind", "Ordenar por tipo"), action: sortBy("kind") },
            { text: mark(sort === "date", "Ordenar por fecha"), action: sortBy("date") },
            { separator: true },
            { text: "Cambiar fondo de pantalla…", action: () => SettingsApp.show("Wallpaper.qml") }
        ];
    }

    function iconMenu(entry) {
        return [
            { text: "Abrir", action: () => Desktop.open(entry) },
            { text: "Vista rápida", action: () => AppWindows.quickLook(entry.path) },
            { text: "Renombrar", action: () => { Desktop.renaming = entry.name; } },
            { separator: true },
            { text: "Mover a la papelera", action: () => Desktop.trash(entry) }
        ];
    }

    WallpaperImage {
        anchors.fill: parent
        visible: !Wallpapers.animated
        readonly property string file: Wallpapers.pathFor(win.screen.name)
        source: file !== "" ? Files.toUrl(file) : ""
        fillMode: win.fillMode(Settings.options.wallpaperMode)
    }

    WidgetsLayer {
        anchors.fill: parent
        z: 1
        visible: win.primary
    }

    // Clic en el fondo: quita la selección; clic derecho: menú del escritorio.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            Desktop.renaming = "";
            win.selected = "";
            if (mouse.button === Qt.RightButton)
                win.showMenu(mouse.x, mouse.y, win.backgroundMenu());
        }
    }

    // Archivos arrastrados desde otra aplicación: se copian al Escritorio.
    DropArea {
        anchors.fill: parent
        onDropped: drop => {
            if (drop.hasUrls)
                Desktop.copyIn(drop.urls.map(u => decodeURIComponent(u.toString().replace(/^file:\/\//, ""))));
        }
    }

    Item {
        id: area
        visible: win.primary && Settings.options.desktopIcons

        readonly property real inset: Settings.options.dockAutoHide ? 0 : Settings.options.dockSize + 30
        readonly property string dockPos: Settings.options.dockPosition
        readonly property real cellW: Settings.options.desktopIconSize + 36
        readonly property real cellH: Settings.options.desktopIconSize + 50
        readonly property int rows: Math.max(1, Math.floor(height / cellH))
        readonly property var cells: Desktop.layout(rows)

        anchors {
            fill: parent
            topMargin: Settings.options.barHeight + 10
            leftMargin: 14 + (dockPos === "left" ? inset : 0)
            rightMargin: 14 + (dockPos === "right" ? inset : 0)
            bottomMargin: 14 + (dockPos === "bottom" ? inset : 0)
        }

        Repeater {
            model: Desktop.entries
            delegate: DesktopIcon {
                id: icon
                required property var modelData
                readonly property var cell: area.cells[modelData.name] ?? { c: 0, r: 0 }

                entry: modelData
                iconSize: Settings.options.desktopIconSize
                selected: win.selected === modelData.name
                areaItem: area
                width: area.cellW
                height: area.cellH
                x: area.width - (cell.c + 1) * area.cellW
                y: cell.r * area.cellH

                onClicked: {
                    win.selected = modelData.name;
                    if (Desktop.renaming !== modelData.name)
                        Desktop.renaming = "";
                }
                onOpened: Desktop.open(modelData)
                onMenuRequested: (sx, sy) => {
                    win.selected = modelData.name;
                    win.showMenu(sx, sy, win.iconMenu(modelData));
                }
                onDropped: (ax, ay) => {
                    const c = Math.max(0, Math.floor((area.width - ax) / area.cellW));
                    const r = Math.max(0, Math.min(area.rows - 1, Math.floor(ay / area.cellH)));
                    const taken = Object.keys(area.cells).some(n => n !== modelData.name
                        && area.cells[n].c === c && area.cells[n].r === r);
                    if (!taken)
                        Desktop.setPosition(modelData.name, c, r);
                }
            }
        }
    }

    Item {
        id: menuPoint
        width: 1
        height: 1
    }

    PopupMenu {
        id: menu
        anchorItem: menuPoint
    }
}
