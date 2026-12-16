import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import QtQuick
import QtQuick.Controls
import qs.components
import qs.services

// Notas: archivos Markdown reales en Documentos/Notas, con guardado automático, formato y búsqueda.
FloatingWindow {
    id: win
    title: "Notas"
    visible: AppWindows.notesOpen
    color: Theme.windowColor
    implicitWidth: 920
    implicitHeight: 620

    readonly property string dir: (Files.userDirs.documents || Files.home + "/Documents") + "/Notas"
    property string current: ""           // ruta de la nota abierta
    property bool preview: false
    property string query: ""
    property var hits: []                 // rutas que contienen la búsqueda (en el contenido)
    property bool saved: true
    property bool loading: false

    onVisibleChanged: {
        if (!visible) { win.flush(); AppWindows.notesOpen = false; return; }
        Quickshell.execDetached(["mkdir", "-p", dir]);
        if (AppWindows.notesFile !== "") open(AppWindows.notesFile);
    }
    Connections {
        target: AppWindows
        function onNotesFileChanged() { if (win.visible && AppWindows.notesFile !== "") win.open(AppWindows.notesFile) }
    }

    function open(path) {
        flush();
        current = path;
        loading = true;
        file.path = "";
        file.path = path;
        preview = false;
    }

    function flush() {
        if (current !== "" && !saved) { file.setText(editor.text); saved = true; }
    }

    function newNote() {
        flush();
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH.mm.ss");
        const p = dir + "/Nota " + stamp + ".md";
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$2" && printf "# Nota nueva\\n\\n" > "$1"', "sh", p, dir]);
        openLater.path = p;
        openLater.restart();
    }
    Timer { id: openLater; property string path; interval: 250; onTriggered: win.open(path) }

    function trashCurrent() {
        const p = current;
        current = "";
        editor.text = "";
        saved = true;
        Files.trash([p]);
    }

    // Formato Markdown sobre la selección (o la palabra bajo el cursor si no hay selección)
    function wrap(mark) {
        const a = editor.selectionStart, b = editor.selectionEnd;
        const sel = editor.selectedText;
        editor.insert(a, mark);
        editor.insert(b + mark.length, mark);
        editor.select(a + mark.length, b + mark.length);
        editor.forceActiveFocus();
    }
    function prefixLine(prefix) {
        const t = editor.text;
        const pos = editor.cursorPosition;
        const start = t.lastIndexOf("\n", pos - 1) + 1;
        editor.insert(start, prefix);
        editor.forceActiveFocus();
    }

    FileView {
        id: file
        blockLoading: true
        onLoaded: { win.loading = true; editor.text = file.text(); win.saved = true; win.loading = false; }
    }

    Timer { id: autosave; interval: 700; onTriggered: win.flush() }

    // Búsqueda en el contenido
    onQueryChanged: { if (query.trim() === "") hits = []; else grep.running = true }
    Process {
        id: grep
        command: ["grep", "-rilF", "--include=*.md", "--", win.query.trim(), win.dir]
        stdout: StdioCollector { onStreamFinished: win.hits = text.split("\n").filter(l => l !== "") }
    }

    FolderListModel {
        id: model
        folder: Files.toUrl(win.dir)
        nameFilters: ["*.md"]
        showDirs: false
        sortField: FolderListModel.Time
        sortReversed: false
    }

    function visibleNote(i) {
        const name = model.get(i, "fileName"), path = model.get(i, "filePath");
        const q = query.trim().toLowerCase();
        return q === "" || name.toLowerCase().includes(q) || hits.includes(path);
    }

    // --- lista ---
    Rectangle {
        id: side
        width: 250
        height: parent.height
        color: Theme.sidebarColor

        Column {
            anchors { fill: parent; margins: 10 }
            spacing: 8
            Row {
                width: parent.width
                spacing: 6
                GlassField {
                    width: parent.width - 36
                    placeholder: "Buscar"
                    onTextChanged: win.query = text
                    onEscaped: text = ""
                }
                BarButton { icon: "plus"; onTapped: win.newNote() }
            }
            ListView {
                width: parent.width
                height: parent.height - 50
                clip: true
                model: model
                spacing: 2
                delegate: Item {
                    required property int index
                    required property string fileName
                    required property string filePath
                    required property var fileModified
                    width: ListView.view.width
                    height: win.visibleNote(index) ? 48 : 0
                    visible: height > 0
                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: win.current === filePath ? Theme.accent : "transparent"
                    }
                    Column {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        Label { width: parent.width; elide: Text.ElideRight; text: fileName.replace(/\.md$/, ""); font.bold: true; color: win.current === filePath ? "white" : Theme.text }
                        Label { text: Qt.formatDateTime(fileModified, "d MMM yyyy HH:mm"); font.pixelSize: 10; color: win.current === filePath ? "#ddffffff" : Theme.textSecondary }
                    }
                    TapHandler { onTapped: win.open(filePath) }
                }
            }
        }
    }

    // --- editor ---
    Item {
        anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom }

        Rectangle { anchors.fill: parent; color: Theme.windowBg }

        Rectangle {
            id: tools
            width: parent.width
            height: 44
            color: Theme.card
            visible: win.current !== ""
            Row {
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 6
                GlassButton { text: "N"; enabled: !win.preview; onClicked: win.wrap("**") }
                GlassButton { text: "K"; enabled: !win.preview; onClicked: win.wrap("*") }
                GlassButton { text: "Título"; enabled: !win.preview; onClicked: win.prefixLine("# ") }
                GlassButton { text: "Lista"; enabled: !win.preview; onClicked: win.prefixLine("- ") }
                GlassButton { text: "Tarea"; enabled: !win.preview; onClicked: win.prefixLine("- [ ] ") }
                GlassButton { text: "Código"; enabled: !win.preview; onClicked: win.wrap("`") }
            }
            Row {
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 6
                Label { anchors.verticalCenter: parent.verticalCenter; text: win.saved ? "Guardado" : "Guardando…"; font.pixelSize: 11; color: Theme.textSecondary }
                GlassButton { text: win.preview ? "Editar" : "Vista"; onClicked: { win.flush(); win.preview = !win.preview; } }
                GlassButton { text: "Papelera"; onClicked: win.trashCurrent() }
            }
        }

        ScrollView {
            visible: win.current !== "" && !win.preview
            anchors { top: tools.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
            TextArea {
                id: editor
                wrapMode: TextEdit.Wrap
                color: Theme.text
                selectionColor: Theme.accent
                font.family: Theme.fontFamilies[0]
                font.pixelSize: 14
                padding: 18
                background: null
                onTextChanged: { if (!win.loading && win.current !== "") { win.saved = false; autosave.restart(); } }
            }
        }

        ScrollView {
            visible: win.current !== "" && win.preview
            anchors { top: tools.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
            Text {
                width: parent.width
                padding: 18
                text: editor.text
                textFormat: Text.MarkdownText
                wrapMode: Text.Wrap
                color: Theme.text
                font.family: Theme.fontFamilies[0]
                font.pixelSize: 14
                onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
            }
        }

        Label {
            visible: win.current === ""
            anchors.centerIn: parent
            text: "Elige una nota o crea una nueva (+)"
            color: Theme.textSecondary
        }
    }
}
