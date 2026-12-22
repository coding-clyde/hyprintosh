import Quickshell
import QtQuick
import qs.components
import qs.services

// Atajos: un atajo agrupa acciones (abrir app, comando, aviso, alternar ajuste, captura)
// y puede tener una combinación de teclas. Se guarda al cambiar cada campo.
FloatingWindow {
    id: win
    title: "Atajos"
    visible: AppWindows.shortcutsOpen
    color: Theme.windowColor
    implicitWidth: 760
    implicitHeight: 560

    onVisibleChanged: if (!visible) AppWindows.shortcutsOpen = false

    property string current: ""
    readonly property var w: Workflows.find(current)

    // Opciones que se recorren con el botón de cada acción
    function optionsFor(type) {
        if (type === "toggle") return Workflows.toggles;
        if (type === "shot") return ["screen", "window", "region"];
        return null;
    }
    function typeText(type) {
        return Workflows.types.find(t => t.value === type)?.text ?? type;
    }

    function patch(p) { if (w) Workflows.update(current, p) }
    function setAction(i, p) {
        const acts = w.actions.slice();
        acts[i] = Object.assign({}, acts[i], p);
        patch({ actions: acts });
    }
    function removeAction(i) {
        patch({ actions: w.actions.filter((_, j) => j !== i) });
    }
    function addAction(type) {
        const acts = w.actions.concat([{ type: type, value: type === "shot" ? "screen" : (type === "toggle" ? Workflows.toggles[0] : "") }]);
        patch({ actions: acts });
    }
    function cycleType(i) {
        const types = Workflows.types.map(t => t.value);
        const next = types[(types.indexOf(w.actions[i].type) + 1) % types.length];
        setAction(i, { type: next, value: optionsFor(next) ? optionsFor(next)[0] : "" });
    }
    function cycleValue(i) {
        const opts = optionsFor(w.actions[i].type);
        if (!opts) return;
        const next = opts[(opts.indexOf(w.actions[i].value) + 1) % opts.length];
        setAction(i, { value: next });
    }

    // --- lista ---
    Rectangle {
        id: side
        width: 220
        height: parent.height
        color: Theme.sidebarColor

        SidebarLights { window: win }

        Column {
            anchors { fill: parent; margins: 10; topMargin: Theme.sidebarTop }
            spacing: 8
            Row {
                width: parent.width
                spacing: 6
                Label { width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter; text: "Atajos"; font.bold: true }
                BarButton { icon: "plus"; onTapped: win.current = Workflows.add() }
            }
            ListView {
                width: parent.width
                height: parent.height - 40
                clip: true
                spacing: 2
                model: Workflows.list
                delegate: Item {
                    required property var modelData
                    width: ListView.view.width
                    height: 40
                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: win.current === modelData.id ? Theme.accent : "transparent"
                    }
                    Column {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        Label { width: parent.width; elide: Text.ElideRight; text: modelData.name; font.bold: true; color: win.current === modelData.id ? "white" : Theme.text }
                        Label { text: (modelData.key ? modelData.key + " · " : "") + modelData.actions.length + " acciones"; font.pixelSize: 10; color: win.current === modelData.id ? "#ddffffff" : Theme.textSecondary }
                    }
                    TapHandler { onTapped: win.current = modelData.id }
                }
            }
        }
    }

    // --- editor ---
    Item {
        anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom }

        Rectangle { anchors.fill: parent; color: Theme.windowBg }
        DragArea { width: parent.width; height: 16; window: win }

        Label {
            visible: !win.w
            anchors.centerIn: parent
            text: "Crea un atajo con + o elige uno"
            color: Theme.textSecondary
        }

        Flickable {
            visible: !!win.w
            anchors.fill: parent
            anchors.margins: 18
            contentHeight: editorCol.implicitHeight
            clip: true

            Column {
                id: editorCol
                width: parent.width
                spacing: 12

                Label { text: "Nombre"; color: Theme.textSecondary; font.pixelSize: 11 }
                GlassField {
                    width: parent.width
                    text: win.w ? win.w.name : ""
                    onCommitted: value => win.patch({ name: value.trim() !== "" ? value.trim() : "Atajo" })
                }

                Label { text: "Combinación de teclas (opcional)"; color: Theme.textSecondary; font.pixelSize: 11 }
                GlassField {
                    width: parent.width
                    text: win.w ? win.w.key : ""
                    placeholder: "SUPER + ALT + 1"
                    onCommitted: value => win.patch({ key: value.trim() })
                }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    color: Theme.textSecondary
                    font.pixelSize: 11
                    text: "Usa el formato de Hyprland: SUPER, ALT, CTRL, SHIFT y una tecla. Cambia el atajo con Enter."
                }

                Label { text: "Acciones (se ejecutan en orden)"; color: Theme.textSecondary; font.pixelSize: 11 }

                Repeater {
                    model: win.w ? win.w.actions : []
                    delegate: Row {
                        required property int index
                        required property var modelData
                        width: editorCol.width
                        spacing: 6

                        GlassButton { text: win.typeText(modelData.type); width: 120; onClicked: win.cycleType(index) }
                        GlassField {
                            width: parent.width - 120 - 36 - 12
                            visible: win.optionsFor(modelData.type) === null
                            text: modelData.value
                            placeholder: modelData.type === "app" ? "firefox.desktop" : (modelData.type === "notify" ? "Texto del aviso" : "Comando de shell")
                            onCommitted: value => win.setAction(index, { value: value })
                        }
                        GlassButton {
                            visible: win.optionsFor(modelData.type) !== null
                            width: parent.width - 120 - 36 - 12
                            text: modelData.value
                            onClicked: win.cycleValue(index)
                        }
                        GlassButton { text: "×"; onClicked: win.removeAction(index) }
                    }
                }

                Row {
                    spacing: 6
                    GlassButton { text: "+ Abrir app"; onClicked: win.addAction("app") }
                    GlassButton { text: "+ Comando"; onClicked: win.addAction("cmd") }
                    GlassButton { text: "+ Aviso"; onClicked: win.addAction("notify") }
                    GlassButton { text: "+ Ajuste"; onClicked: win.addAction("toggle") }
                    GlassButton { text: "+ Captura"; onClicked: win.addAction("shot") }
                }

                Row {
                    spacing: 6
                    topPadding: 12
                    GlassButton { text: "Ejecutar"; onClicked: Workflows.runById(win.current) }
                    GlassButton { text: "Eliminar"; onClicked: { Workflows.remove(win.current); win.current = "" } }
                }
            }
        }
    }

    WindowRim {}
}
