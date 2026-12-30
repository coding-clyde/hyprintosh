import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

PanelWindow {
    id: dock
    property var modelData
    screen: modelData

    WlrLayershell.namespace: "hyprintosh-dock"

    readonly property string pos: Settings.options.dockPosition
    readonly property bool vertical: pos !== "bottom"
    readonly property real configSize: Settings.options.dockSize
    // Tamaño real de los iconos: si no caben en la pantalla, el Dock se encoge hasta que quepan.
    // Los márgenes y huecos se encogen a la vez, así que se despeja el tamaño en una sola cuenta.
    readonly property real size: {
        let icons = 0, seps = 0;
        for (const it of items) {
            if (it.type === "sep") seps++;
            else icons++;
        }
        const screenLen = !screen ? 1920 : (vertical ? screen.height - Settings.options.barHeight : screen.width);
        const perIcon = icons + (2 * Theme.dockKitPad + Theme.dockKitGap * Math.max(0, items.length - 1)) / Theme.dockKitIcon
            + (zoom - 1) * 2.5;      // sitio para la ampliación
        const fit = perIcon > 0 ? (screenLen * 0.96 - seps * 14) / perIcon : configSize;
        return Math.max(16, Math.min(configSize, Math.floor(fit)));
    }
    readonly property real zoom: Settings.options.dockZoom
    readonly property bool autoHide: Settings.options.dockAutoHide
    // Medidas del kit (icono 36, margen 8, hueco 9, lado de pared 11) escaladas con el tamaño real del icono.
    readonly property real k: size / Theme.dockKitIcon
    readonly property real pad: Theme.dockKitPad * k
    readonly property real padWall: Theme.dockKitPadWall * k
    readonly property real gap: Theme.dockKitGap * k

    property bool revealed: false
    readonly property bool expanded: !autoHide || revealed || menu.open

    readonly property real fullThickness: size * zoom + pad + padWall
    // Longitud fija (sin ampliar): la ventana no cambia de tamaño mientras se amplían los iconos.
    readonly property real baseLength: items.reduce((a, it) => a + (it.type === "sep" ? 14 : size) + gap, -gap)
    readonly property real fullLength: baseLength + pad * 2 + (zoom - 1) * size * 2.5
    // Centro de cada elemento sin ampliar: la ampliación se calcula con esto, no con posiciones que ella misma mueve.
    readonly property var baseCenters: {
        const out = [];
        let x = 0;
        for (const it of items) {
            const s = it.type === "sep" ? 14 : size;
            out.push(x + s / 2);
            x += s + gap;
        }
        return out;
    }

    // Siempre ancla los dos extremos del eje largo: así el tamaño de la ventana
    // se recalcula bien al cambiar la posición del Dock (izquierda/abajo/derecha).
    anchors {
        top: vertical
        bottom: true
        left: pos !== "right"
        right: pos !== "left"
    }
    margins {
        bottom: pos === "bottom" ? 6 : 0
        left: pos === "left" ? 6 : 0
        right: pos === "right" ? 6 : 0
    }
    implicitWidth: vertical ? (expanded ? fullThickness : 2) : fullLength
    implicitHeight: vertical ? fullLength : (expanded ? fullThickness : 2)
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: autoHide ? 0 : size + pad + padWall + 12
    color: "transparent"

    // Pide a Hyprland actualizar la lista de ventanas cuando cambia algo.
    Timer {
        id: refresh
        interval: 80
        onTriggered: {
            Hyprland.refreshToplevels();
            rebuildTimer.restart();
        }
    }
    // Da tiempo a Hyprland a actualizar la lista de ventanas antes de reconstruir el Dock.
    Timer {
        id: rebuildTimer
        interval: 150
        onTriggered: dock.rebuild()
    }
    Connections {
        target: Settings.options
        function onDockPinnedChanged() { dock.rebuild() }
        function onDockShowMinimizedChanged() { dock.rebuild() }
    }
    // Instalar o quitar una app (o que la lista llegue tarde al arrancar) también cambia el Dock.
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { dock.itemsKey = ""; dock.rebuild() }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            // Solo al abrir, cerrar o mover ventanas; los cambios de título no alteran el Dock.
            if (["openwindow", "closewindow", "movewindow", "movewindowv2"].includes(event.name))
                refresh.restart();
        }
    }

    Timer {
        id: hideTimer
        interval: 450
        onTriggered: dock.revealed = false
    }

    function focusWindow(w) {
        Hypr.dispatch("focuswindow address:" + w.addr);
    }

    function restore(w) {
        Hypr.dispatch("movetoworkspacesilent " + Hyprland.focusedWorkspace.id + ",address:" + w.addr);
        focusWindow(w);
    }

    function activate(it) {
        if (it.type === "launchpad")
            return Panels.toggle("launchpad");
        if (it.type === "finder" && it.windows.length === 0 && it.hidden.length === 0)
            return AppWindows.openFinder("");
        if (it.type === "trash")
            return AppWindows.openFinder(Files.trashDir);
        if (it.type === "mini")
            return restore(it.window);
        if (it.windows.length > 0) {
            const active = Hyprland.activeToplevel?.lastIpcObject?.address;
            const i = it.windows.findIndex(w => w.addr === active);
            focusWindow(it.windows[(i + 1) % it.windows.length]);
        } else if (it.hidden.length > 0) {
            restore(it.hidden[0]);
        } else if (it.entry) {
            it.entry.execute();
        }
    }

    function menuFor(it) {
        if (it.type === "launchpad")
            return [{ text: "Abrir Launchpad", action: () => Panels.toggle("launchpad") }];
        if (it.type === "finder") {
            return Files.places.map(p => ({ text: p.name, action: () => AppWindows.openFinder(p.path) }));
        }
        if (it.type === "trash") {
            return [
                { text: "Abrir papelera", action: () => AppWindows.openFinder(Files.trashDir) },
                { text: "Vaciar papelera", action: () => Alerts.emptyTrash() }
            ];
        }
        if (it.type === "mini") {
            return [
                { text: "Restaurar", action: () => dock.restore(it.window) },
                { text: "Cerrar", dispatch: "closewindow address:" + it.window.addr }
            ];
        }
        const e = [];
        if (it.entry) {
            e.push({ text: it.windows.length ? "Abrir nueva ventana" : "Abrir", action: () => it.entry.execute() });
            for (const a of it.entry.actions)
                e.push({ text: a.name, action: () => a.execute() });
            e.push({ separator: true });
            e.push(it.pinned
                ? { text: "Quitar del Dock", action: () => DockPins.unpin(it.id) }
                : { text: "Mantener en el Dock", action: () => DockPins.pin(it.id) });
        }
        if (it.windows.length > 0) {
            if (e.length > 0)
                e.push({ separator: true });
            e.push({ text: "Cerrar", action: () => { for (const w of it.windows) Hypr.dispatch("closewindow address:" + w.addr); } });
        }
        return e;
    }

    // Lista del Dock por secciones: fijas | abiertas sin anclar | minimizadas | papelera.
    // Entre secciones con contenido va un separador. Solo se reemplaza cuando cambia algo
    // de verdad, para que los iconos no se vuelvan a crear en cada evento de Hyprland.
    property var items: []
    property string itemsKey: ""

    function rebuild() {
        const groups = {}, hidden = {}, mini = [];
        for (const t of Hyprland.toplevels.values) {
            const o = t.lastIpcObject;
            if (!o || !o.class || o.mapped === false)
                continue;
            const sh = Windows.shellIdentity(o);
            // Las apps de Hyprintosh usan su lanzador .desktop: así se pueden anclar.
            const e = sh ? DesktopEntries.byId(sh.id) : DesktopEntries.heuristicLookup(o.class);
            const id = sh && sh.id === "hyprintosh-finder" ? sh.id : (e ? e.id : (sh ? "shell:" + sh.name : "class:" + o.class));
            // Sin lanzador .desktop, la clase de la ventana da el icono y la inicial: cada app se distingue.
            const w = { addr: o.address, title: o.title, id, entry: e,
                        icon: sh ? sh.icon : (e ? null : o.class.toLowerCase()), name: sh ? sh.name : o.class };
            if (o.workspace && o.workspace.name === "special:minimized") {
                mini.push(w);
                (hidden[id] = hidden[id] || []).push(w);
            } else {
                (groups[id] = groups[id] || []).push(w);
            }
        }

        // Las ventanas de Finder se agrupan en su icono fijo, sin crear un segundo Finder.
        const finder = "hyprintosh-finder";
        const fixed = [{ type: "finder", id: "finder", windows: groups[finder] || [], hidden: hidden[finder] || [] },
                       { type: "launchpad", id: "launchpad" }];
        const seen = { [finder]: true };
        for (const id of Settings.options.dockPinned) {
            const e = DesktopEntries.byId(id);
            if (!e || seen[id])
                continue;
            seen[id] = true;
            fixed.push({ type: "app", id, entry: e, pinned: true, windows: groups[id] || [], hidden: hidden[id] || [] });
        }
        const open = [];
        for (const id of Object.keys(groups)) {
            if (!seen[id])
                open.push({ type: "app", id, entry: groups[id][0].entry, icon: groups[id][0].icon, name: groups[id][0].name, pinned: false, windows: groups[id], hidden: hidden[id] || [] });
        }
        const minis = Settings.options.dockShowMinimized
            ? mini.map(w => ({ type: "mini", id: w.addr, entry: w.entry, icon: w.icon, name: w.name, window: w })) : [];

        const sections = [fixed];
        if (open.length) sections.push(open);
        if (minis.length) sections.push(minis);
        sections.push([{ type: "trash", id: "trash" }]);

        const out = [];
        sections.forEach((sec, i) => {
            if (i > 0) out.push({ type: "sep", id: "sep" + i });
            for (const it of sec) out.push(it);
        });

        // Clave de comparación: solo tipos, ids y ventanas (sin títulos, que cambian a menudo).
        const key = out.map(it => [it.type, it.id, (it.windows || []).map(w => w.addr).join(","),
            (it.hidden || []).map(w => w.addr).join(","), it.type === "mini" ? it.window.title : ""].join("~")).join("|");
        if (key !== itemsKey) {
            itemsKey = key;
            items = out;
        }
    }

    Component.onCompleted: {
        DockPins.ensureDefaults();   // primer arranque: ancla las aplicaciones de serie
        rebuild();
        refresh.restart();
    }

    function magnify(center, mouse) {
        if (mouse < 0 || zoom <= 1)
            return 1;
        const t = Math.max(0, 1 - Math.abs(center - mouse) / (size * 2.4));
        return 1 + (zoom - 1) * (0.5 - 0.5 * Math.cos(Math.PI * t));
    }

    PopupMenu {
        id: menu
        edges: dock.pos === "bottom" ? Edges.Top : (dock.pos === "left" ? Edges.Right : Edges.Left)
        gravity: edges
        // El menú se abre por encima del icono ampliado (que sobresale de la placa), sin pisarlo.
        gap: dock.pad + 6 + dock.size * (dock.zoom - 1)
    }

    HoverHandler {
        id: windowHover
        onHoveredChanged: {
            if (hovered) {
                hideTimer.stop();
                dock.revealed = true;
            } else {
                hideTimer.restart();
            }
        }
    }

    // Solo son clicables el Dock y la zona donde se amplían sus iconos; el resto de la ventana deja pasar el ratón.
    mask: Region { item: hitArea }

    Item {
        id: hitArea
        readonly property real over: dock.size * dock.zoom
        x: plate.x - over
        y: plate.y - over
        width: plate.width + over * 2
        height: plate.height + over * 2
    }

    GlassSurface {
        id: plate
        radius: Math.min(Theme.radiusDock * dock.k, Math.min(width, height) / 2)
        color: Theme.dockFill
        border.width: 1
        border.color: Theme.dockEdge
        width: dock.vertical ? dock.size + dock.pad + dock.padWall : grid.length + dock.pad * 2
        height: dock.vertical ? grid.length + dock.pad * 2 : dock.size + dock.pad + dock.padWall

        // Posición con x/y y no con anclajes condicionales: al cambiar de lado, un anclaje puesto a
        // «undefined» deja el ancho o alto antiguos y la placa queda descolocada.
        x: dock.pos === "left" ? 0 : (dock.pos === "right" ? parent.width - width : (parent.width - width) / 2)
        y: dock.vertical ? (parent.height - height) / 2 : parent.height - height

        Grid {
            id: grid
            // El lado pegado al borde de pantalla es el más ancho (11): ahí van los puntos de «app abierta».
            x: dock.pos === "left" ? dock.padWall : dock.pad
            y: dock.pad
            flow: dock.vertical ? Grid.TopToBottom : Grid.LeftToRight
            // Sin fijar las columnas, Grid usa 4 y los iconos a partir del quinto caen a otra fila.
            columns: dock.vertical ? 1 : Math.max(1, dock.items.length)
            spacing: dock.gap
            readonly property real length: dock.vertical ? implicitHeight : implicitWidth

            HoverHandler {
                id: gridHover
            }
            // En coordenadas de la ventana y contra la posición sin ampliar: al ampliar, la rejilla
            // crece y se desplaza, y la ampliación quedaba corrida hacia el final del Dock.
            readonly property real mouse: !gridHover.hovered ? -1
                : dock.vertical ? gridHover.point.scenePosition.y - (dock.height - dock.baseLength) / 2
                                : gridHover.point.scenePosition.x - (dock.width - dock.baseLength) / 2

            Repeater {
                model: dock.items
                delegate: DockIcon {
                    required property int index
                    required property var modelData
                    itemData: modelData
                    size: dock.size
                    position: dock.pos
                    target: dock.magnify(dock.baseCenters[index] ?? 0, grid.mouse)

                    onClicked: dock.activate(modelData)
                    onRightClicked: {
                        menu.entries = dock.menuFor(modelData);
                        menu.anchorItem = this;
                        menu.open = true;
                    }
                    onDropped: offset => {
                        const from = Settings.options.dockPinned.indexOf(modelData.id);
                        if (from >= 0)
                            DockPins.move(from, from + Math.round(offset / (dock.size + dock.gap)));
                    }
                    onFilesDropped: urls => Files.trash(urls.map(u => Files.fromUrl(u)))
                }
            }
        }
    }
}
