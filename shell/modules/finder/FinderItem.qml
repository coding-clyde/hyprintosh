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
        color: root.selected ? Qt.alpha(Theme.accent, 0.35) : "transparent"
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
            name: root.entry.isDir ? "folder" : Files.iconFor(root.entry.kind)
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

    // Vista de lista
    Row {
        visible: root.listMode
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
        spacing: 10

        Image {
            visible: root.thumb !== ""
            width: 20; height: 20
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(40, 40)
            source: root.thumb
        }
        AppIcon {
            visible: root.thumb === ""
            size: 20
            name: root.entry.isDir ? "folder" : Files.iconFor(root.entry.kind)
            label: root.entry.name
        }
        Label {
            visible: !root.renaming
            width: parent.width - 260
            text: root.entry.name
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
        }
        GlassField {
            visible: root.renaming
            width: parent.width - 260
            text: root.entry.name
            onVisibleChanged: if (visible) focusInput()
            onAccepted: root.finder.commitRename(root.entry, text)
            onEscaped: root.finder.renaming = ""
        }
        Label {
            width: 80
            text: root.entry.isDir ? "—" : Files.humanSize(root.entry.size)
            color: Theme.textSecondary
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            width: 150
            text: Qt.formatDateTime(root.entry.modified, "d MMM yyyy HH:mm")
            color: Theme.textSecondary
            anchors.verticalCenter: parent.verticalCenter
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
