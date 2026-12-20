import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Qt.labs.folderlistmodel
import QtQuick
import qs.components
import qs.services

// Finder: navegación, búsqueda, vistas de iconos y lista, papelera y operaciones reales sobre archivos.
FloatingWindow {
    id: win
    title: "Finder"
    visible: AppWindows.finderOpen
    color: Theme.windowColor
    implicitWidth: 980
    implicitHeight: 640

    onVisibleChanged: {
        if (!visible) AppWindows.finderOpen = false;
        else if (path === "") go(AppWindows.finderPath !== "" ? AppWindows.finderPath : Files.home);
    }

    Connections {
        target: AppWindows
        function onFinderPathChanged() { if (win.visible && AppWindows.finderPath !== "") win.go(AppWindows.finderPath) }
    }

    // --- estado ---
    property string path: ""
    property var back: []
    property var forward: []
    property string view: "icons"          // icons | list
    property string query: ""
    property var selection: []
    property string renaming: ""
    property var items: []
    readonly property bool inTrash: path === Files.trashDir
    // Ventana con foco (para atenuar semáforos y selección de la barra lateral).
    readonly property bool focused: Hyprland.activeToplevel?.title === title
    readonly property bool searching: query.trim() !== ""
    readonly property var selectedEntries: items.filter(e => selection.includes(e.path))

    function go(p, fromHistory) {
        if (p === path) return;
        if (!fromHistory && path !== "") { back = back.concat([path]); forward = []; }
        path = p;
        query = "";
        selection = [];
        renaming = "";
    }
    function goBack() {
        if (back.length === 0) return;
        forward = forward.concat([path]);
        const p = back[back.length - 1];
        back = back.slice(0, -1);
        go(p, true);
    }
    function goForward() {
        if (forward.length === 0) return;
        back = back.concat([path]);
        const p = forward[forward.length - 1];
        forward = forward.slice(0, -1);
        go(p, true);
    }
    function goUp() { if (path !== "/") go(Files.dirName(path)) }

    // Tramos de la ruta: "/" y luego cada carpeta con su ruta completa
    function crumbs() {
        const out = [{ name: "/", path: "/" }];
        let acc = "";
        for (const p of path.split("/").filter(x => x !== "")) {
            acc += "/" + p;
            out.push({ name: p, path: acc });
        }
        return out;
    }

    function select(p, additive) {
        if (additive) selection = selection.includes(p) ? selection.filter(x => x !== p) : selection.concat([p]);
        else selection = [p];
    }

    function openEntry(e) {
        if (inTrash) return;
        if (e.isDir) go(e.path); else Files.open(e.path, false);
    }

    function newFolder() {
        const name = Files.freeName("carpeta sin título", items.map(e => e.name));
        Files.mkdir(path, name);
        pendingRename = path + "/" + name;
    }
    property string pendingRename: ""

    function commitRename(e, newName) {
        renaming = "";
        Files.rename(e.path, newName);
    }

    // --- contenido ---
    function rebuild() {
        const out = [];
        for (let i = 0; i < model.count; i++) {
            const name = model.get(i, "fileName"), isDir = model.get(i, "fileIsDir");
            out.push({ name: name, path: model.get(i, "filePath"), isDir: isDir, size: model.get(i, "fileSize"),
                       modified: model.get(i, "fileModified"), kind: Files.kind(name, isDir) });
        }
        items = out;
        if (pendingRename !== "" && out.some(e => e.path === pendingRename)) {
            selection = [pendingRename];
            renaming = pendingRename;
            pendingRename = "";
        }
    }

    FolderListModel {
        id: model
        folder: win.path !== "" && !win.searching ? Files.toUrl(win.path) : ""
        showDirsFirst: true
        showHidden: false
        showDotAndDotDot: false
        sortField: FolderListModel.Name
        onCountChanged: win.rebuild()
        onStatusChanged: if (status === FolderListModel.Ready) win.rebuild()
    }
    Connections {
        target: model
        function onModelReset() { win.rebuild() }
        function onRowsInserted() { win.rebuild() }
        function onRowsRemoved() { win.rebuild() }
    }

    // Búsqueda recursiva por nombre dentro de la carpeta actual
    Timer { id: searchDelay; interval: 300; onTriggered: if (win.searching) find.running = true }
    onQueryChanged: { find.running = false; if (searching) searchDelay.restart(); else { selection = []; rebuild(); } }

    Process {
        id: find
        command: ["sh", "-c", 'find "$1" -iname "*$2*" -not -path "*/.*" 2>/dev/null | head -300', "sh", win.path, win.query.trim()]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const p of text.split("\n")) {
                    if (p === "" || p === win.path) continue;
                    const name = Files.baseName(p);
                    out.push({ name: name, path: p, isDir: false, size: 0, modified: new Date(0), kind: Files.kind(name, false) });
                }
                win.items = out;
            }
        }
    }

    // --- menús ---
    Item { id: menuHost; anchors.fill: parent }
    Item { id: menuPoint; width: 1; height: 1 }
    PopupMenu { id: menu; anchorItem: menuPoint }

    function showMenu(item, x, y, entries) {
        const p = item.mapToItem(menuHost, x, y);
        menuPoint.x = p.x;
        menuPoint.y = p.y;
        menu.entries = entries;
        menu.open = true;
    }

    function shareEntries(paths) {
        return KdeConnect.devices.filter(d => d.reachable && d.paired)
            .map(d => ({ text: "Enviar a " + d.name, action: () => paths.forEach(p => Files.share(d.id, p)) }));
    }

    function itemMenu(item, x, y) {
        const sel = selectedEntries.map(e => e.path);
        if (sel.length === 0) return;
        const one = selectedEntries.length === 1 ? selectedEntries[0] : null;
        if (inTrash) {
            showMenu(item, x, y, [
                { text: "Restaurar", action: () => sel.forEach(p => Files.restore(p)) },
                { text: "Eliminar para siempre", action: () => sel.forEach(p => Files.deleteForever(p)) }
            ]);
            return;
        }
        const e = [
            { text: "Abrir", action: () => selectedEntries.forEach(s => win.openEntry(s)) },
            { text: "Vista rápida", action: () => AppWindows.quickLook(sel[0]) },
            { separator: true },
            { text: "Copiar", action: () => Files.copy(sel, false) },
            { text: "Cortar", action: () => Files.copy(sel, true) }
        ];
        if (one) e.push({ text: "Renombrar", action: () => { win.renaming = one.path; } });
        e.push({ text: "Mover a la papelera", action: () => { Files.trash(sel); win.selection = []; } });
        const share = shareEntries(sel);
        if (share.length > 0) e.push({ separator: true }, ...share);
        showMenu(item, x, y, e);
    }

    function backgroundMenu(item, x, y) {
        if (inTrash) {
            showMenu(item, x, y, [{ text: "Vaciar la papelera", action: () => Files.emptyTrash() }]);
            return;
        }
        showMenu(item, x, y, [
            { text: "Carpeta nueva", action: () => win.newFolder() },
            { text: "Pegar" + (Files.clip.paths.length > 0 ? " (" + Files.clip.paths.length + ")" : ""), action: () => Files.paste(win.path) },
            { separator: true },
            { text: win.view === "icons" ? "Ver como lista" : "Ver como iconos", action: () => { win.view = win.view === "icons" ? "list" : "icons"; } },
            { text: "Abrir en terminal", command: ["kitty", "--directory", win.path] }
        ]);
    }

    // --- teclado ---
    Item {
        anchors.fill: parent
        focus: !searchField.activeFocus && win.renaming === ""
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space && win.selection.length > 0) { AppWindows.quickLook(win.selection[0]); event.accepted = true; }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { win.selectedEntries.forEach(e => win.openEntry(e)); event.accepted = true; }
            else if (event.key === Qt.Key_Delete && !win.inTrash) { Files.trash(win.selection); win.selection = []; event.accepted = true; }
            else if (event.key === Qt.Key_F2 && win.selection.length === 1) { win.renaming = win.selection[0]; event.accepted = true; }
            else if (event.key === Qt.Key_Backspace) { win.goUp(); event.accepted = true; }
            else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_C) { Files.copy(win.selection, false); event.accepted = true; }
            else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_X) { Files.copy(win.selection, true); event.accepted = true; }
            else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_V) { Files.paste(win.path); event.accepted = true; }
            else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) { searchField.focusInput(); event.accepted = true; }
            else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_A) { win.selection = win.items.map(e => e.path); event.accepted = true; }
        }
    }

    // --- interfaz ---
    FinderSidebar {
        id: sidebar
        finder: win
        windowActive: win.focused
        height: parent.height
    }

    Item {
        anchors { left: sidebar.right; right: parent.right; top: parent.top; bottom: parent.bottom }

        Rectangle { anchors.fill: parent; color: Theme.windowBg }

        // barra de herramientas
        Rectangle {
            id: toolbar
            width: parent.width
            height: Theme.sidebarTop
            color: Theme.windowBg

            Row {
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2
                ToolbarGroup {
                    anchors.verticalCenter: parent.verticalCenter
                    ToolbarButton { icon: "chevron-left"; enabledState: win.back.length > 0; onTapped: win.goBack() }
                    ToolbarButton { icon: "chevron-right"; enabledState: win.forward.length > 0; onTapped: win.goForward() }
                    ToolbarButton { icon: "chevron-up"; enabledState: win.path !== "/"; onTapped: win.goUp() }
                }
                ToolbarGroup {
                    visible: !win.inTrash && !win.searching
                    anchors.verticalCenter: parent.verticalCenter
                    ToolbarButton { icon: "terminal"; onTapped: Quickshell.execDetached(["kitty", "--directory", win.path]) }
                }
                // Ruta completa: cada tramo es clicable y lleva a esa carpeta
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    spacing: 4
                    visible: !win.inTrash && !win.searching
                    Repeater {
                        model: win.crumbs()
                        delegate: Row {
                            required property int index
                            required property var modelData
                            spacing: 4
                            Label { visible: index > 0; text: "›"; color: Theme.textSecondary }
                            Label {
                                text: modelData.name
                                font.bold: index === win.crumbs().length - 1
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.go(modelData.path) }
                            }
                        }
                    }
                }
                Label {
                    visible: win.inTrash || win.searching
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    text: win.inTrash ? "Papelera" : "Resultados en " + Files.baseName(win.path)
                    font.bold: true
                }
            }

            Row {
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 4
                ToolbarGroup {
                    visible: !win.inTrash
                    anchors.verticalCenter: parent.verticalCenter
                    ToolbarButton { icon: "folder-plus"; onTapped: win.newFolder() }
                }
                ToolbarSegmented {
                    anchors.verticalCenter: parent.verticalCenter
                    model: ["grid", "list"]
                    currentIndex: win.view === "list" ? 1 : 0
                    onPicked: index => win.view = index === 1 ? "list" : "icons"
                }
                GlassField {
                    id: searchField
                    width: 190
                    placeholder: "Buscar"
                    anchors.verticalCenter: parent.verticalCenter
                    onTextChanged: win.query = text
                    onEscaped: { text = ""; win.query = ""; }
                }
            }
        }

        Label {
            visible: win.items.length === 0
            anchors.centerIn: parent
            text: win.inTrash ? "La papelera está vacía" : (win.searching ? "Sin resultados" : "Carpeta vacía")
            color: Theme.textSecondary
        }

        // Clic en zona vacía: deseleccionar o menú contextual (los elementos lo consumen antes)
        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onTapped: (point, button) => {
                win.selection = [];
                win.renaming = "";
                if (button === Qt.RightButton) win.backgroundMenu(parent, point.position.x, point.position.y);
            }
        }

        GridView {
            visible: win.view === "icons"
            anchors { top: toolbar.bottom; bottom: statusBar.top; left: parent.left; right: parent.right; margins: 8 }
            clip: true
            cellWidth: 112
            cellHeight: 112
            model: win.view === "icons" ? win.items : []
            delegate: FinderItem {
                required property var modelData
                finder: win
                entry: modelData
                width: GridView.view.cellWidth
                height: GridView.view.cellHeight
            }
        }

        ListView {
            visible: win.view === "list"
            anchors { top: toolbar.bottom; bottom: statusBar.top; left: parent.left; right: parent.right; margins: 8 }
            clip: true
            model: win.view === "list" ? win.items : []
            delegate: FinderItem {
                required property var modelData
                finder: win
                entry: modelData
                listMode: true
                width: ListView.view.width
                height: 30
            }
        }

        Rectangle {
            id: statusBar
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            height: 26
            color: Theme.card
            Label {
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                font.pixelSize: 11
                color: Theme.textSecondary
                text: win.selection.length > 0 ? win.selection.length + " de " + win.items.length + " seleccionados" : win.items.length + " elementos"
            }
        }
    }

    WindowRim {}
}
