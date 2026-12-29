import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Galería: imágenes y vídeos de Imágenes y Vídeos. Las imágenes se ven aquí; los vídeos se reproducen con mpv.
FloatingWindow {
    id: win
    title: "Galería"
    visible: AppWindows.galleryOpen
    color: Theme.windowBg
    implicitWidth: 1000
    implicitHeight: 660

    property var all: []               // [{ path, name, kind }]
    property string filter: "all"      // all | image | video
    property string viewing: ""        // archivo abierto en el visor
    property real zoom: 1
    readonly property var shown: filter === "all" ? all : all.filter(e => e.kind === filter)
    readonly property int viewIndex: shown.findIndex(e => e.path === viewing)

    onVisibleChanged: {
        if (!visible) { AppWindows.galleryOpen = false; viewing = ""; return; }
        scan.running = true;
        if (AppWindows.galleryFile !== "") showFile(AppWindows.galleryFile);
    }
    Connections {
        target: AppWindows
        function onGalleryFileChanged() { if (win.visible && AppWindows.galleryFile !== "") win.showFile(AppWindows.galleryFile) }
    }

    function showFile(p) {
        if (Files.kind(Files.baseName(p), false) === "video") { play(p); return; }
        if (!all.some(e => e.path === p)) all = [{ path: p, name: Files.baseName(p), kind: "image" }].concat(all);
        viewing = p;
        zoom = 1;
    }
    function play(p) {
        if (System.tools["mpv"] === true) Quickshell.execDetached(["mpv", "--force-window=yes", "--", p]);
        else Quickshell.execDetached(["xdg-open", p]);
    }
    // En el visor las flechas pasan solo por las imágenes: un vídeo abría mpv sin pedirlo.
    function step(d) {
        const images = shown.filter(e => e.kind !== "video");
        if (images.length === 0) return;
        const i = images.findIndex(e => e.path === viewing);
        viewing = images[(i + d + images.length) % images.length].path;
        zoom = 1;
    }
    function trashCurrent() {
        const p = viewing;
        step(1);
        Files.trash([p]);
        all = all.filter(e => e.path !== p);
        if (viewing === p) viewing = "";
    }
    // Lo borrado o movido desde el Finder desaparece también de aquí.
    Connections {
        target: Files
        function onOperated() { if (win.visible) rescan.restart() }
    }
    Timer { id: rescan; interval: 300; onTriggered: { scan.running = false; scan.running = true; } }

    Process {
        id: scan
        command: ["sh", "-c", `for d in "$@"; do [ -d "$d" ] && find "$d" -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' -o -iname '*.bmp' -o -iname '*.avif' -o -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.avi' \\) -not -path '*/.*' -printf '%T@ %p\\n'; done | sort -rn | head -3000 | cut -d' ' -f2-`,
            "sh", Files.userDirs.pictures || Files.home + "/Pictures", Files.userDirs.videos || Files.home + "/Videos"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const p of text.split("\n")) {
                    if (p === "") continue;
                    const name = Files.baseName(p);
                    out.push({ path: p, name: name, kind: Files.kind(name, false) });
                }
                win.all = out;
            }
        }
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (win.viewing === "") return;
            if (event.key === Qt.Key_Right) { win.step(1); event.accepted = true; }
            else if (event.key === Qt.Key_Left) { win.step(-1); event.accepted = true; }
            else if (event.key === Qt.Key_Escape) { win.viewing = ""; event.accepted = true; }
            else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) { win.zoom = Math.min(8, win.zoom * 1.25); event.accepted = true; }
            else if (event.key === Qt.Key_Minus) { win.zoom = Math.max(0.2, win.zoom / 1.25); event.accepted = true; }
            else if (event.key === Qt.Key_0) { win.zoom = 1; event.accepted = true; }
            else if (event.key === Qt.Key_Delete) { win.trashCurrent(); event.accepted = true; }
        }
    }

    // barra superior
    Rectangle {
        id: top
        width: parent.width
        height: Theme.sidebarTop
        color: Theme.windowBg

        DragArea { anchors.fill: parent; window: win }
        WindowLights { window: win; x: 18; anchors.verticalCenter: parent.verticalCenter }
        Row {
            anchors { left: parent.left; leftMargin: 90; verticalCenter: parent.verticalCenter }
            spacing: 6
            BarButton { visible: win.viewing !== ""; icon: "chevron-left"; onTapped: win.viewing = "" }
            Repeater {
                model: [{ id: "all", t: "Todo" }, { id: "image", t: "Imágenes" }, { id: "video", t: "Vídeos" }]
                delegate: Rectangle {
                    required property var modelData
                    visible: win.viewing === ""
                    width: tl.implicitWidth + 20
                    height: 28
                    radius: 14
                    color: win.filter === modelData.id ? Theme.accent : "transparent"
                    Label { id: tl; anchors.centerIn: parent; text: modelData.t; color: win.filter === modelData.id ? "white" : Theme.text }
                    TapHandler { onTapped: win.filter = modelData.id }
                }
            }
            Label {
                visible: win.viewing !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: Files.baseName(win.viewing) + "  (" + (win.viewIndex + 1) + "/" + win.shown.length + ")"
                font.bold: true
            }
        }
        Row {
            visible: win.viewing !== ""
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 6
            GlassButton { text: "−"; onClicked: win.zoom = Math.max(0.2, win.zoom / 1.25) }
            GlassButton { text: "100 %"; onClicked: win.zoom = 1 }
            GlassButton { text: "+"; onClicked: win.zoom = Math.min(8, win.zoom * 1.25) }
            GlassButton { text: "Finder"; onClicked: AppWindows.openFinder(Files.dirName(win.viewing)) }
            GlassButton { text: "Papelera"; onClicked: win.trashCurrent() }
        }
        Label {
            visible: win.viewing === ""
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            text: win.shown.length + (win.shown.length === 1 ? " elemento" : " elementos")
            color: Theme.textSecondary
        }
    }

    // cuadrícula
    GridView {
        visible: win.viewing === ""
        anchors { top: top.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 10 }
        clip: true
        cellWidth: 170
        cellHeight: 170
        model: win.viewing === "" ? win.shown : []
        delegate: Item {
            required property var modelData
            width: GridView.view.cellWidth
            height: GridView.view.cellHeight
            readonly property string src: modelData.kind === "image" ? Files.toUrl(modelData.path) : Thumbs.get(modelData.path, "video")
            Rectangle { anchors.fill: parent; anchors.margins: 4; radius: 10; color: Theme.card; clip: true
                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(340, 340)
                    source: parent.parent.src
                }
                Label {
                    visible: parent.parent.src === ""
                    anchors.centerIn: parent
                    text: modelData.kind === "video" ? "▶" : "…"
                    font.pixelSize: 28
                    color: Theme.textSecondary
                }
                Rectangle {
                    visible: modelData.kind === "video"
                    anchors { right: parent.right; bottom: parent.bottom; margins: 6 }
                    width: 22; height: 22; radius: 11
                    color: "#99000000"
                    Label { anchors.centerIn: parent; text: "▶"; color: "white"; font.pixelSize: 10 }
                }
            }
            TapHandler { onTapped: modelData.kind === "video" ? win.play(modelData.path) : (win.zoom = 1, win.viewing = modelData.path) }
        }
    }

    Label {
        visible: win.viewing === "" && win.shown.length === 0
        anchors.centerIn: parent
        text: "No hay imágenes ni vídeos en Imágenes o Vídeos"
        color: Theme.textSecondary
    }

    // visor
    Rectangle {
        visible: win.viewing !== ""
        anchors { top: top.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
        color: "#101012"
        Flickable {
            id: flick
            anchors.fill: parent
            clip: true
            contentWidth: Math.max(width, img.width)
            contentHeight: Math.max(height, img.height)
            Image {
                id: img
                x: Math.max(0, (flick.width - width) / 2)
                y: Math.max(0, (flick.height - height) / 2)
                width: sourceSize.width > 0 ? Math.min(flick.width, sourceSize.width * 2) * win.zoom : 0
                height: sourceSize.width > 0 ? width * sourceSize.height / sourceSize.width : 0
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                source: win.viewing !== "" ? Files.toUrl(win.viewing) : ""
            }
            WheelHandler {
                acceptedModifiers: Qt.ControlModifier
                onWheel: event => win.zoom = Math.max(0.2, Math.min(8, win.zoom * (event.angleDelta.y > 0 ? 1.15 : 1 / 1.15)))
            }
        }
        Rectangle {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 10 }
            width: 36; height: 36; radius: 18; color: "#66000000"
            Icon { anchors.centerIn: parent; name: "chevron-left"; size: 18; color: "white" }
            TapHandler { onTapped: win.step(-1) }
        }
        Rectangle {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 10 }
            width: 36; height: 36; radius: 18; color: "#66000000"
            Icon { anchors.centerIn: parent; name: "chevron-right"; size: 18; color: "white" }
            TapHandler { onTapped: win.step(1) }
        }
    }

    WindowRim {}
}
