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

    // También con la ventana cerrada: si no, al reabrirla se quedaba en la carpeta anterior.
    Connections {
        target: AppWindows
        function onFinderPathChanged() { if (AppWindows.finderPath !== "") win.go(AppWindows.finderPath) }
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
    property string sortKey: "name"       // name | modified | size | kind
    property bool sortDesc: false
    readonly property bool inTrash: path === Files.trashDir
    // Ventana con foco (para atenuar semáforos y selección de la barra lateral).
    readonly property bool focused: Hyprland.activeToplevel?.title === title
    readonly property bool searching: query.trim() !== ""
    readonly property var selectedEntries: items.filter(e => selection.includes(e.path))

    function go(p, fromHistory) {
        if (p === path) { query = ""; return; }     // pulsar la carpeta actual sale de la búsqueda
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

    function sorted(list) {
        const key = sortKey, sign = sortDesc ? -1 : 1;
        const val = e => key === "modified" ? e.modified.getTime() : key === "size" ? (e.isDir ? -1 : e.size)
            : key === "kind" ? Files.kindLabel(e) : e.name.toLowerCase();
        return list.slice().sort((a, b) => {
            if (key === "name" && a.isDir !== b.isDir) return a.isDir ? -1 : 1;
            const x = val(a), y = val(b);
            return sign * (typeof x === "string" ? x.localeCompare(y) : x - y);
        });
    }
    function sortBy(key) {
        if (sortKey === key) sortDesc = !sortDesc;
        else { sortKey = key; sortDesc = key === "modified" || key === "size"; }
        items = sorted(items);
    }

    // Al tocar la lista, el teclado vuelve a ella (Supr, Espacio, Ctrl+C…) aunque antes se buscara.
    function focusView() { keys.forceActiveFocus() }

    function select(p, additive) {
        focusView();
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
        items = sorted(out);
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
    Timer { id: searchDelay; interval: 300; onTriggered: if (win.searching) { find.running = false; find.running = true; } }
    // Los resultados de búsqueda no se actualizan solos: se repite tras cada operación.
    Connections {
        target: Files
        function onOperated() { if (win.searching) { win.selection = []; searchDelay.restart(); } }
    }
    onQueryChanged: { if (query === "" && searchField.text !== "") searchField.text = ""; find.running = false; if (searching) searchDelay.restart(); else { selection = []; rebuild(); } }

    Process {
        id: find
        // Salta lo oculto sin descartar la propia carpeta aunque su ruta lo sea (~/.config).
        // Los caracteres comodín del texto buscado se toman al pie de la letra.
        command: ["sh", "-c", 'find "$1" -mindepth 1 -name ".*" -prune -o -iname "*$2*" -printf "%Y\\t%s\\t%T@\\t%p\\n" 2>/dev/null | head -300',
                  "sh", win.path, win.query.trim().replace(/[\\*?\[\]]/g, "\\$&")]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    if (line === "") continue;
                    const [type, size, mtime, ...rest] = line.split("\t");
                    const p = rest.join("\t"), name = Files.baseName(p), isDir = type === "d";
                    out.push({ name: name, path: p, isDir: isDir, size: Number(size), modified: new Date(mtime * 1000), kind: Files.kind(name, isDir) });
                }
                win.items = win.sorted(out);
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
                { text: "Eliminar para siempre", action: () => Alerts.deleteForever(sel) }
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
            showMenu(item, x, y, [{ text: "Vaciar la papelera", action: () => Alerts.emptyTrash() }]);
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
        id: keys
        anchors.fill: parent
        focus: win.renaming === ""
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space && win.selection.length > 0) { AppWindows.quickLook(win.selection[0]); event.accepted = true; }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { win.selectedEntries.forEach(e => win.openEntry(e)); event.accepted = true; }
            else if (event.key === Qt.Key_Delete && !win.inTrash) { Files.trash(win.selection); win.selection = []; event.accepted = true; }
            // En la papelera no se renombra ni se pega: «Restaurar» busca el archivo por su nombre.
            else if (event.key === Qt.Key_F2 && win.selection.length === 1 && !win.inTrash) { win.renaming = win.selection[0]; event.accepted = true; }
            else if (event.key === Qt.Key_Backspace) { win.goUp(); event.accepted = true; }
            else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_C) { Files.copy(win.selection, false); event.accepted = true; }
            else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_X) { Files.copy(win.selection, true); event.accepted = true; }
            else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_V && !win.inTrash) { Files.paste(win.path); event.accepted = true; }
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

        // Barra unificada: atrás/adelante, título con subtítulo y cápsulas, sin franja propia.
        Item {
            id: toolbar
            width: parent.width
            height: Theme.sidebarTop

            // Solo la zona libre mueve la ventana: arrastrar un botón lo estira, no arrastra la ventana.
            DragArea { anchors { left: nav.right; right: tools.left; top: parent.top; bottom: parent.bottom } window: win }

            ToolbarGroup {
                id: nav
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                ToolbarButton { icon: "chevron-left"; enabledState: win.back.length > 0; onTapped: win.goBack() }
                ToolbarButton { icon: "chevron-right"; enabledState: win.forward.length > 0; onTapped: win.goForward() }
                ToolbarButton { icon: "chevron-up"; enabledState: win.path !== "/"; onTapped: win.goUp() }
            }
            Column {
                anchors { left: nav.right; leftMargin: 10; right: tools.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    elide: Text.ElideRight
                    font.bold: true
                    text: win.inTrash ? "Papelera" : win.searching ? "Resultados en " + Files.baseName(win.path)
                        : win.path === "/" ? "Sistema" : Files.baseName(win.path)
                }
                Label {
                    width: parent.width
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    color: Theme.textSecondary
                    text: win.selection.length > 0 ? win.selection.length + " de " + win.items.length + (win.selection.length === 1 ? " seleccionado" : " seleccionados")
                        : win.items.length + (win.items.length === 1 ? " elemento" : " elementos")
                }
            }

            Row {
                id: tools
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 8
                ToolbarSegmented {
                    anchors.verticalCenter: parent.verticalCenter
                    model: ["grid", "list"]
                    currentIndex: win.view === "list" ? 1 : 0
                    onPicked: index => win.view = index === 1 ? "list" : "icons"
                }
                ToolbarGroup {
                    visible: !win.inTrash && !win.searching
                    anchors.verticalCenter: parent.verticalCenter
                    ToolbarButton { icon: "folder-plus"; onTapped: win.newFolder() }
                    ToolbarButton { icon: "terminal"; onTapped: Quickshell.execDetached(["kitty", "--directory", win.path]) }
                }
                GlassField {
                    id: searchField
                    width: 180
                    implicitHeight: Theme.controlXL
                    radius: height / 2
                    placeholder: "Buscar"
                    anchors.verticalCenter: parent.verticalCenter
                    onTextChanged: win.query = text
                    onEscaped: { text = ""; win.query = ""; }
                }
            }
        }

        // Cabecera de columnas de la vista de lista (clic para ordenar).
        Item {
            id: columns
            visible: win.view === "list"
            anchors { top: toolbar.bottom; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10 }
            height: visible ? 24 : 0

            component Head: Label {
                property string key
                property string title
                height: columns.height
                verticalAlignment: Text.AlignVCenter
                text: title + (win.sortKey === key ? (win.sortDesc ? "  ▾" : "  ▴") : "")
                font.pixelSize: 11
                font.bold: win.sortKey === key
                color: win.sortKey === key ? Theme.text : Theme.textSecondary
                TapHandler { onTapped: win.sortBy(parent.key) }
            }
            Head { key: "name"; title: "Nombre"; x: 34; width: parent.width - 390 }
            Head { key: "modified"; title: "Fecha de modificación"; x: parent.width - 340; width: 140 }
            Head { key: "size"; title: "Tamaño"; x: parent.width - 190; width: 70 }
            Head { id: kindHead; key: "kind"; title: "Clase"; x: parent.width - 104; width: 100 }
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Theme.cardSeparator }
        }

        Label {
            visible: win.items.length === 0
            z: 1            // por encima de las franjas de la vista de lista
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
                win.focusView();
                if (button === Qt.RightButton) win.backgroundMenu(parent, point.position.x, point.position.y);
            }
        }

        GridView {
            visible: win.view === "icons"
            anchors { top: toolbar.bottom; bottom: pathBar.top; left: parent.left; right: parent.right; margins: 8 }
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

        // Filas alternas: llegan hasta abajo aunque haya pocos elementos.
        Item {
            visible: win.view === "list"
            anchors.fill: list
            clip: true
            Column {
                y: -(((list.contentY % 44) + 44) % 44)
                width: parent.width
                Repeater {
                    model: win.view === "list" ? Math.ceil(list.height / 22) + 2 : 0
                    delegate: Rectangle {
                        required property int index
                        width: parent.width
                        height: 22
                        radius: 6
                        color: index % 2 === 0 ? Theme.rowAlt : "transparent"
                    }
                }
            }
        }

        ListView {
            id: list
            visible: win.view === "list"
            anchors { top: columns.bottom; bottom: pathBar.top; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10; topMargin: 4 }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: win.view === "list" ? win.items : []
            delegate: FinderItem {
                required property var modelData
                finder: win
                entry: modelData
                listMode: true
                width: ListView.view.width
                height: 22
            }
        }

        // Barra de ruta, como la de Finder: cada tramo lleva a esa carpeta.
        Item {
            id: pathBar
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            height: visible ? 26 : 0
            visible: !win.inTrash && !win.searching
            clip: true
            Rectangle { width: parent.width; height: 1; color: Theme.cardSeparator }
            Row {
                // Si la ruta no cabe, se ve el final (la carpeta actual).
                x: Math.min(12, parent.width - width - 12)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Repeater {
                    model: win.crumbs()
                    delegate: Row {
                        required property int index
                        required property var modelData
                        spacing: 4
                        Label { visible: index > 0; text: "›"; font.pixelSize: 11; color: Theme.textSecondary }
                        Icon { name: "folder"; size: 11; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                        Label {
                            text: modelData.name
                            font.pixelSize: 11
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.go(modelData.path) }
                        }
                    }
                }
            }
        }
    }

    WindowRim {}
}
