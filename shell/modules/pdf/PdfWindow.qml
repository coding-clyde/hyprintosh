import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Visor de PDF y documentos. Renderiza con poppler (pdfinfo, pdftoppm); los documentos de Office/ODF
// se convierten antes a PDF con LibreOffice si está instalado.
FloatingWindow {
    id: win
    title: "Visor"
    visible: AppWindows.pdfOpen
    color: Theme.windowBg
    implicitWidth: 860
    implicitHeight: 700

    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/hyprintosh/pdf"
    property string source: ""         // PDF real a mostrar
    property int pages: 0
    property int page: 1
    property int dpi: 100
    property string status: ""
    property string image: ""

    onVisibleChanged: if (!visible) AppWindows.pdfOpen = false; else load(AppWindows.pdfFile)
    Connections {
        target: AppWindows
        function onPdfFileChanged() { if (win.visible) win.load(AppWindows.pdfFile) }
    }

    function load(file) {
        if (file === "") return;
        pages = 0; page = 1; image = ""; source = "";
        if (file.toLowerCase().endsWith(".pdf")) { source = file; status = ""; info.running = true; return; }
        status = "Convirtiendo documento…";
        convert.command = ["sh", "-c", 'mkdir -p "$2" && (libreoffice --headless --convert-to pdf --outdir "$2" "$1" >/dev/null 2>&1 || soffice --headless --convert-to pdf --outdir "$2" "$1" >/dev/null 2>&1); b=$(basename "$1"); echo "$2/${b%.*}.pdf"', "sh", file, cacheDir];
        convert.running = true;
    }

    function render() {
        if (source === "" || pages === 0) return;
        status = "";
        const out = cacheDir + "/p" + Thumbs.key(source) + "-" + page + "-" + dpi;
        draw.command = ["sh", "-c", 'mkdir -p "$4"; [ -s "$3.png" ] || pdftoppm -png -r "$2" -f "$5" -l "$5" -singlefile "$1" "$3"; echo "$3.png"', "sh", source, String(dpi), out, cacheDir, String(page)];
        draw.running = true;
    }
    onPageChanged: render()
    onDpiChanged: render()

    function go(p) { page = Math.max(1, Math.min(pages, p)) }

    Process {
        id: convert
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim();
                convertDone.path = f;
                convertDone.restart();
            }
        }
    }
    Timer {
        id: convertDone
        property string path
        interval: 10
        onTriggered: {
            checkFile.command = ["test", "-s", path];
            checkFile.target = path;
            checkFile.running = true;
        }
    }
    Process {
        id: checkFile
        property string target
        onExited: code => {
            if (code === 0) { win.source = target; win.status = ""; info.running = true; }
            else {
                win.status = "No se pudo convertir (¿está instalado LibreOffice?). Abriendo con la aplicación del sistema.";
                Quickshell.execDetached(["xdg-open", AppWindows.pdfFile]);
            }
        }
    }

    Process {
        id: info
        command: ["sh", "-c", 'command -v pdfinfo >/dev/null || { echo "##nopoppler"; exit 0; }; pdfinfo "$1" 2>/dev/null | sed -n "s/^Pages: *//p"', "sh", win.source]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.indexOf("##nopoppler") >= 0) {
                    win.status = "Falta poppler (sudo pacman -S poppler). Abriendo con la aplicación del sistema.";
                    Quickshell.execDetached(["xdg-open", win.source]);
                    return;
                }
                win.pages = parseInt(text) || 0;
                if (win.pages === 0) win.status = "No se pudo leer el PDF.";
                else win.render();
            }
        }
    }

    Process {
        id: draw
        stdout: StdioCollector { onStreamFinished: win.image = "file://" + text.trim() }
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Right || event.key === Qt.Key_PageDown) { win.go(win.page + 1); event.accepted = true; }
            else if (event.key === Qt.Key_Left || event.key === Qt.Key_PageUp) { win.go(win.page - 1); event.accepted = true; }
            else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) { win.dpi = Math.min(300, win.dpi + 20); event.accepted = true; }
            else if (event.key === Qt.Key_Minus) { win.dpi = Math.max(40, win.dpi - 20); event.accepted = true; }
        }
    }

    Rectangle {
        id: bar
        width: parent.width
        height: Theme.sidebarTop
        color: Theme.windowBg

        DragArea { anchors.fill: parent; window: win }
        WindowLights { window: win; x: 18; anchors.verticalCenter: parent.verticalCenter }
        Label { anchors { left: parent.left; leftMargin: 90; verticalCenter: parent.verticalCenter } width: Math.min(300, bar.width - 460); elide: Text.ElideMiddle; font.bold: true; text: Files.baseName(AppWindows.pdfFile) }
        Row {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 6
            GlassButton { text: "−"; onClicked: win.dpi = Math.max(40, win.dpi - 20) }
            GlassButton { text: "+"; onClicked: win.dpi = Math.min(300, win.dpi + 20) }
            BarButton { icon: "chevron-left"; opacity: win.page > 1 ? 1 : 0.35; onTapped: win.go(win.page - 1) }
            Label { anchors.verticalCenter: parent.verticalCenter; text: win.pages > 0 ? win.page + " / " + win.pages : "—" }
            BarButton { icon: "chevron-right"; opacity: win.page < win.pages ? 1 : 0.35; onTapped: win.go(win.page + 1) }
            GlassButton { text: "Abrir fuera"; onClicked: Quickshell.execDetached(["xdg-open", AppWindows.pdfFile]) }
        }
    }

    Rectangle {
        anchors { top: bar.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
        color: Theme.dark ? "#2a2a2d" : "#d4d4d9"
        Flickable {
            id: flick
            anchors.fill: parent
            clip: true
            contentWidth: Math.max(width, pageImg.width + 40)
            contentHeight: pageImg.height + 40
            Image {
                id: pageImg
                x: Math.max(20, (flick.width - width) / 2)
                y: 20
                asynchronous: true
                cache: false
                source: win.image
            }
        }
        Label {
            visible: win.status !== ""
            anchors.centerIn: parent
            width: parent.width - 80
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: win.status
            color: Theme.textSecondary
        }
    }

    WindowRim {}
}
