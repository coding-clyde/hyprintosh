import Quickshell
import QtQuick
import qs.components
import qs.services

// Un archivo o carpeta del Escritorio.
Item {
    id: root

    required property var entry
    required property real iconSize
    required property bool selected
    required property Item areaItem      // sistema de coordenadas estable para arrastrar
    property real dragX: 0
    property real dragY: 0
    property bool dragging: false

    readonly property bool renaming: Desktop.renaming === entry.name
    readonly property bool isImage: ["png", "jpg", "jpeg", "webp", "bmp", "gif"].includes(entry.suffix)

    signal clicked()
    signal opened()
    signal menuRequested(real sx, real sy)
    signal dropped(real ax, real ay)    // centro del icono en coordenadas del área

    function iconName() {
        if (entry.isDir) return "folder";
        switch (entry.suffix) {
            case "pdf": return "application-pdf";
            case "mp3": case "flac": case "ogg": case "wav": case "opus": return "audio-x-generic";
            case "mp4": case "mkv": case "webm": case "avi": return "video-x-generic";
            case "zip": case "tar": case "gz": case "xz": case "7z": case "rar": return "package-x-generic";
            case "desktop": case "sh": case "appimage": return "application-x-executable";
            default: return "text-x-generic";
        }
    }

    z: dragging ? 10 : 0
    opacity: dragging ? 0.8 : 1
    transform: Translate { x: root.dragX; y: root.dragY }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 2
        width: root.iconSize + 8
        height: root.iconSize + 8
        radius: 10
        color: root.selected ? Theme.highlight : "transparent"
    }

    Image {
        id: thumb
        visible: root.isImage
        anchors.horizontalCenter: parent.horizontalCenter
        y: 6
        width: root.iconSize
        height: root.iconSize
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(256, 256)
        source: root.isImage ? Files.toUrl(root.entry.path) : ""
    }

    AppIcon {
        visible: !root.isImage
        anchors.horizontalCenter: parent.horizontalCenter
        y: 6
        size: root.iconSize
        name: root.iconName()
        label: root.entry.name
    }

    Rectangle {
        id: labelBox
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.iconSize + 12
        width: parent.width - 8
        height: Math.min(label.implicitHeight, 34) + 4
        radius: 5
        color: root.renaming ? Theme.card : (root.selected ? Theme.accent : "transparent")
        border.width: root.renaming ? 1 : 0
        border.color: Theme.accent

        Label {
            id: label
            visible: !root.renaming
            anchors.fill: parent
            anchors.margins: 2
            text: root.entry.name
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: 12
            color: "white"
            style: Text.Outline
            styleColor: root.selected ? "transparent" : "#99000000"
        }

        TextInput {
            id: edit
            visible: root.renaming
            anchors.fill: parent
            anchors.margins: 2
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
            selectByMouse: true
            clip: true
            onVisibleChanged: {
                if (visible) {
                    text = root.entry.name;
                    forceActiveFocus();
                    selectAll();
                }
            }
            Keys.onReturnPressed: Desktop.rename(root.entry, text)
            Keys.onEnterPressed: Desktop.rename(root.entry, text)
            Keys.onEscapePressed: Desktop.renaming = ""
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: !root.renaming
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        property real startX: 0
        property real startY: 0

        onPressed: mouse => {
            const p = mapToItem(root.areaItem, mouse.x, mouse.y);
            startX = p.x;
            startY = p.y;
            root.clicked();
        }
        onPositionChanged: mouse => {
            if (!(pressedButtons & Qt.LeftButton))
                return;
            const p = mapToItem(root.areaItem, mouse.x, mouse.y);
            if (!root.dragging && Math.hypot(p.x - startX, p.y - startY) > 8)
                root.dragging = true;
            if (root.dragging) {
                root.dragX = p.x - startX;
                root.dragY = p.y - startY;
            }
        }
        onReleased: mouse => {
            if (root.dragging) {
                // Centro del icono tras el arrastre, en coordenadas del área (el icono es hijo directo de ella).
                const cx = root.x + root.width / 2 + root.dragX;
                const cy = root.y + root.height / 2 + root.dragY;
                root.dragging = false;
                root.dragX = 0;
                root.dragY = 0;
                root.dropped(cx, cy);
            }
        }
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                const s = mapToItem(null, mouse.x, mouse.y);
                root.menuRequested(s.x, s.y);
            }
        }
        onDoubleClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.opened();
        }
    }
}
