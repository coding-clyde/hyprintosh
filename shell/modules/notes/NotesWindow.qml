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
    property int sortMode: 0             // 0 = fecha de modificación, 1 = nombre
    property string findText: ""         // buscar dentro de la nota abierta
    property bool renaming: false
    property string status: ""           // resultado de exportar, duplicar o renombrar
    onStatusChanged: if (status !== "") statusReset.restart()
    Timer { id: statusReset; interval: 4000; onTriggered: win.status = "" }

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
        // Dos notas en el mismo segundo no comparten archivo: se numera y nunca se sobrescribe.
        runFileOp(["sh", "-c", 'mkdir -p "$1" || exit 1; p="$1/$2.md"; n=2; while [ -e "$p" ]; do p="$1/$2 $n.md"; n=$((n+1)); done; printf "# Nota nueva\\n\\n" > "$p" && printf %s "$p"',
                   "sh", dir, "Nota " + stamp], (code, out) => {
            if (code === 0) win.open(out);
            else win.status = "No se pudo crear la nota";
        });
    }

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
    // Reinicia la búsqueda en cada cambio: si no, quedarían los resultados del texto anterior.
    onQueryChanged: { grep.running = false; if (query.trim() === "") hits = []; else grepDelay.restart() }
    Timer { id: grepDelay; interval: 150; onTriggered: grep.running = true }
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
        sortField: win.sortMode === 0 ? FolderListModel.Time : FolderListModel.Name
        sortReversed: false
    }

    // Atajos de la ventana
    Shortcut { sequence: "Ctrl+N"; onActivated: win.newNote() }
    Shortcut { sequence: "Ctrl+S"; onActivated: win.flush() }
    Shortcut { sequence: "Ctrl+B"; onActivated: if (!win.preview) win.wrap("**") }
    Shortcut { sequence: "Ctrl+I"; onActivated: if (!win.preview) win.wrap("*") }
    Shortcut { sequence: "Ctrl+Shift+C"; onActivated: if (!win.preview) win.wrap("`") }
    Shortcut { sequence: "Ctrl+P"; onActivated: if (win.current !== "") { win.flush(); win.preview = !win.preview } }
    Shortcut { sequence: "Ctrl+F"; onActivated: if (win.current !== "") findField.focusInput() }
    Shortcut { sequence: "Ctrl+Shift+F"; onActivated: searchField.focusInput() }
    Shortcut { sequence: "Ctrl+D"; onActivated: win.duplicate() }

    // Operaciones con archivos (renombrar, duplicar, exportar). Una a la vez.
    property var fileDone: null
    Process {
        id: fileOp
        stdout: StdioCollector { id: fileOut; waitForEnd: true }
        onExited: code => {
            const done = win.fileDone;
            win.fileDone = null;
            if (done) done(code, fileOut.text);
        }
    }
    function runFileOp(cmd, done) {
        if (fileOp.running) return;
        fileDone = done;
        fileOp.command = cmd;
        fileOp.running = true;
    }

    function wordCount() {
        const t = editor.text.trim();
        return (t === "" ? 0 : t.split(/\s+/).length) + " palabras";
    }

    function duplicate() {
        if (current === "") return;
        flush();
        const base = current.replace(/\.md$/, "");
        runFileOp(["sh", "-c", 'p="$2 copia.md"; n=2; while [ -e "$p" ]; do p="$2 copia $n.md"; n=$((n+1)); done; cp -- "$1" "$p" && printf %s "$p"',
                   "sh", current, base], (code, out) => {
            if (code === 0) win.open(out);
            else win.status = "No se pudo duplicar";
        });
    }

    function renameTo(name) {
        const clean = name.trim().replace(/[\/]/g, "-").replace(/\.md$/i, "");
        if (current === "" || clean === "") { renaming = false; return; }
        flush();
        const target = dir + "/" + clean + ".md";
        if (target === current) { renaming = false; return; }
        const old = current;
        runFileOp(["sh", "-c", 'if [ -e "$2" ]; then exit 3; fi; mv -- "$1" "$2"', "sh", old, target], code => {
            renaming = false;
            if (code === 0) { current = ""; win.open(target); win.status = ""; }
            else win.status = code === 3 ? "Ya existe una nota con ese nombre" : "No se pudo renombrar";
        });
    }

    // Exporta la nota a HTML junto a la original. Necesita pandoc (paquete pandoc-cli).
    function exportHtml() {
        if (current === "") return;
        flush();
        const target = current.replace(/\.md$/, "") + ".html";
        runFileOp(["sh", "-c", 'command -v pandoc >/dev/null || exit 4; pandoc -f markdown -t html5 -s -o "$2" "$1"', "sh", current, target], code => {
            if (code === 0) win.status = "Exportada: " + target.split("/").pop();
            else if (code === 4) win.status = "Instala pandoc-cli para exportar";
            else win.status = "No se pudo exportar";
        });
    }

    // Busca el siguiente aparición de findText dentro de la nota abierta.
    function findNext() {
        const q = findText.toLowerCase();
        if (q === "" || current === "") return;
        const t = editor.text.toLowerCase();
        let i = t.indexOf(q, editor.selectionEnd);
        if (i < 0) i = t.indexOf(q);
        if (i >= 0) editor.select(i, i + q.length);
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

        SidebarLights { window: win }

        Column {
            anchors { fill: parent; margins: 10; topMargin: Theme.sidebarTop }
            spacing: 8
            Row {
                width: parent.width
                spacing: 6
                GlassField {
                    id: searchField
                    width: parent.width - 66
                    placeholder: "Buscar"
                    onTextChanged: win.query = text
                    onEscaped: text = ""
                }
                BarButton { icon: "list"; onTapped: win.sortMode = (win.sortMode + 1) % 2 }
                BarButton { icon: "plus"; onTapped: win.newNote() }
            }
            ListView {
                width: parent.width
                height: parent.height - 36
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
                        Label { text: fileModified.toLocaleString(Qt.locale("es_ES"), "d MMM yyyy HH:mm");font.pixelSize: 10; color: win.current === filePath ? "#ddffffff" : Theme.textSecondary }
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
        DragArea { width: parent.width; height: Theme.sidebarTop; window: win }

        Rectangle {
            id: tools
            width: parent.width
            height: win.current !== "" ? Theme.sidebarTop : 0
            color: Theme.windowBg
            visible: win.current !== ""
            DragArea { anchors.fill: parent; window: win }
            // Si la ventana es estrecha (mosaico), los botones de formato se desplazan sin pisarse.
            Flickable {
                anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
                height: formats.height
                contentWidth: formats.width
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick
                Row {
                id: formats
                spacing: 6
                GlassButton { text: "N"; enabled: !win.preview; onClicked: win.wrap("**") }
                GlassButton { text: "K"; enabled: !win.preview; onClicked: win.wrap("*") }
                GlassButton { text: "Título"; enabled: !win.preview; onClicked: win.prefixLine("# ") }
                GlassButton { text: "Lista"; enabled: !win.preview; onClicked: win.prefixLine("- ") }
                GlassButton { text: "Tarea"; enabled: !win.preview; onClicked: win.prefixLine("- [ ] ") }
                GlassButton { text: "Código"; enabled: !win.preview; onClicked: win.wrap("`") }
                GlassButton { text: "Tachado"; enabled: !win.preview; onClicked: win.wrap("~~") }
                GlassButton { text: "1."; enabled: !win.preview; onClicked: win.prefixLine("1. ") }
                GlassButton { text: "Cita"; enabled: !win.preview; onClicked: win.prefixLine("> ") }
                GlassButton { text: "Enlace"; enabled: !win.preview; onClicked: { editor.insert(editor.cursorPosition, "[texto](https://)"); editor.forceActiveFocus() } }
            }
            }
        }

        Rectangle {
            id: tools2
            anchors { top: tools.bottom; left: parent.left; right: parent.right }
            height: 36
            color: Theme.card
            visible: win.current !== ""
            Row {
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 6
                GlassField {
                    id: findField
                    visible: !win.renaming
                    width: 170
                    height: 24
                    placeholder: "Buscar en la nota"
                    onTextChanged: win.findText = text
                    onAccepted: win.findNext()
                    onEscaped: { text = ""; editor.forceActiveFocus() }
                }
                GlassButton { visible: !win.renaming; text: "Siguiente"; onClicked: win.findNext() }
                GlassField {
                    id: renameField
                    visible: win.renaming
                    width: 180
                    height: 24
                    placeholder: "Nombre nuevo"
                    onAccepted: win.renameTo(text)
                    onEscaped: win.renaming = false
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 6
                GlassButton { text: "Renombrar"; onClicked: { win.renaming = !win.renaming; if (win.renaming) renameField.focusInput() } }
                GlassButton { text: "Duplicar"; onClicked: win.duplicate() }
                GlassButton { text: "Exportar HTML"; onClicked: win.exportHtml() }
            }
        }

        // Pie: estado de la nota a la izquierda; vista previa y papelera a la derecha.
        Item {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12; rightMargin: 10 }
            height: visible ? 38 : 0
            visible: win.current !== ""
            Label {
                anchors { left: parent.left; right: footerButtons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                elide: Text.ElideRight
                text: win.status !== "" ? win.status : win.wordCount() + " · " + (win.saved ? "Guardado" : "Guardando…")
                font.pixelSize: 11
                color: Theme.textSecondary
            }
            Row {
                id: footerButtons
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                GlassButton { text: win.preview ? "Editar" : "Vista"; onClicked: { win.flush(); win.preview = !win.preview; } }
                GlassButton { text: "Papelera"; onClicked: win.trashCurrent() }
            }
        }

        ScrollView {
            visible: win.current !== "" && !win.preview
            anchors { top: tools2.bottom; bottom: footer.top; left: parent.left; right: parent.right }
            TextArea {
                id: editor
                wrapMode: TextEdit.Wrap
                color: Theme.text
                selectionColor: Theme.accent
                font.family: Theme.fontFamilies[0]
                font.pixelSize: Settings.options.notesFontSize
                padding: 18
                background: null
                onTextChanged: { if (!win.loading && win.current !== "") { win.saved = false; autosave.restart(); } }
            }
        }

        ScrollView {
            visible: win.current !== "" && win.preview
            anchors { top: tools2.bottom; bottom: footer.top; left: parent.left; right: parent.right }
            Text {
                width: parent.width
                padding: 18
                text: editor.text
                textFormat: Text.MarkdownText
                wrapMode: Text.Wrap
                color: Theme.text
                font.family: Theme.fontFamilies[0]
                font.pixelSize: Settings.options.notesFontSize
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

    WindowRim {}
}
