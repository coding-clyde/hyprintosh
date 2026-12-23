import QtQuick
import qs.components
import qs.services

// Un archivo en Finder: icono (con miniatura si es imagen, vídeo o PDF) o fila de lista.
Item {
    id: root

    required property var finder
    required property var entry       // { name, path, isDir, size, modified, kind }
    property bool listMode: false

    readonly property bool selected: finder.selection.includes(entry.path)
    readonly property bool renaming: finder.renaming === entry.path
    readonly property string thumb: entry.kind === "image" ? Files.toUrl(entry.path) : Thumbs.get(entry.path, entry.kind)

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.listMode ? 0 : 2
        radius: root.listMode ? 6 : 10
        color: !root.selected ? "transparent" : root.listMode ? Theme.selectionFill : Qt.alpha(Theme.accent, 0.35)
    }

    // Vista de iconos
    Item {
        visible: !root.listMode
        anchors.fill: parent

        Image {
            id: big
            visible: root.thumb !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            width: 72
            height: 64
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize: Qt.size(240, 220)
            source: root.thumb
        }
        AppIcon {
            visible: root.thumb === ""
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            size: 64
            name: root.entry.isDir ? "" : Files.iconFor(root.entry.kind)
            // Las carpetas usan siempre el icono propio, como en la referencia.
            fallback: Qt.resolvedUrl(root.entry.isDir ? "../../assets/app-icons/folder.svg" : "../../assets/app-icons/document.svg")
            label: root.entry.name
        }
        Label {
            visible: !root.renaming
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4; bottomMargin: 6 }
            text: root.entry.name
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: 12
        }
        GlassField {
            id: renameBig
            visible: root.renaming
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 }
            text: root.entry.name
            onVisibleChanged: if (visible) focusInput()
            onAccepted: root.finder.commitRename(root.entry, text)
            onEscaped: root.finder.renaming = ""
        }
    }

    // Vista de lista: las columnas caen en las mismas posiciones que la cabecera de FinderWindow.
    Item {
        visible: root.listMode
        anchors.fill: parent

        readonly property color detail: root.selected ? "white" : Theme.textSecondary

        Image {
            visible: root.thumb !== ""
            x: 10; y: 3
            width: 16; height: 16
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(32, 32)
            source: root.thumb
        }
        AppIcon {
            visible: root.thumb === ""
            x: 10; y: 3
            size: 16
            name: root.entry.isDir ? "" : Files.iconFor(root.entry.kind)
            // Las carpetas usan siempre el icono propio, como en la referencia.
            fallback: Qt.resolvedUrl(root.entry.isDir ? "../../assets/app-icons/folder.svg" : "../../assets/app-icons/document.svg")
            label: root.entry.name
        }
        Label {
            visible: !root.renaming
            x: 34
            width: parent.width - 390
            anchors.verticalCenter: parent.verticalCenter
            text: root.entry.name
            elide: Text.ElideRight
            color: root.selected ? "white" : Theme.text
        }
        GlassField {
            visible: root.renaming
            x: 30
            width: parent.width - 390
            height: parent.height
            text: root.entry.name
            onVisibleChanged: if (visible) focusInput()
            onAccepted: root.finder.commitRename(root.entry, text)
            onEscaped: root.finder.renaming = ""
        }
        Label {
            x: parent.width - 340
            anchors.verticalCenter: parent.verticalCenter
            // Los resultados de búsqueda no traen fecha ni tamaño.
            text: root.finder.searching ? "––" : Qt.formatDateTime(root.entry.modified, "d/M/yy, HH:mm")
            color: parent.detail
        }
        Label {
            x: parent.width - 190
            width: 70
            horizontalAlignment: Text.AlignRight
            anchors.verticalCenter: parent.verticalCenter
            text: root.entry.isDir || root.finder.searching ? "––" : Files.humanSize(root.entry.size)
            color: parent.detail
        }
        Label {
            x: parent.width - 104
            width: 100
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
            text: Files.kindLabel(root.entry)
            color: parent.detail
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton && !root.selected)
                root.finder.select(root.entry.path, false);
            else if (mouse.button === Qt.LeftButton)
                root.finder.select(root.entry.path, (mouse.modifiers & Qt.ControlModifier) !== 0);
        }
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.finder.itemMenu(root, mouse.x, mouse.y);
        }
        onDoubleClicked: root.finder.openEntry(root.entry)
    }
}
