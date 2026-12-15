import Quickshell
import QtQuick
import qs.components
import qs.services

// Un elemento del Dock: aplicación, ventana minimizada, separador o papelera.
Item {
    id: root

    required property var itemData
    required property real size
    required property real target      // ampliación calculada por el Dock
    required property string position
    property real dragOffset: 0

    signal clicked()
    signal rightClicked()
    signal dropped(real offset)
    signal filesDropped(var urls)

    readonly property bool vertical: position !== "bottom"
    readonly property bool isSep: itemData.type === "sep"
    readonly property real step: isSep ? 14 : size * mag

    property real mag: isSep ? 1 : target
    Behavior on mag {
        NumberAnimation { duration: 70 }
    }

    readonly property string iconName: itemData.type === "trash" ? "user-trash"
        : (itemData.entry ? itemData.entry.icon : "application-x-executable")
    readonly property bool running: itemData.type === "app"
        && (itemData.windows.length > 0 || itemData.hidden.length > 0)

    width: vertical ? size : step
    height: vertical ? step : size

    transform: Translate {
        x: root.vertical ? 0 : root.dragOffset
        y: root.vertical ? root.dragOffset : 0
    }

    Rectangle {
        visible: root.isSep
        anchors.centerIn: parent
        width: root.vertical ? root.size * 0.6 : 1
        height: root.vertical ? 1 : root.size * 0.6
        color: Theme.glassBorder
    }

    Image {
        visible: !root.isSep
        width: root.size * root.mag
        height: width
        sourceSize: Qt.size(128, 128)
        smooth: true
        mipmap: true
        source: root.iconName.startsWith("/") ? "file://" + root.iconName
                                              : Quickshell.iconPath(root.iconName, "application-x-executable")

        anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
        anchors.left: root.position === "left" ? parent.left : undefined
        anchors.right: root.position === "right" ? parent.right : undefined
        anchors.horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.vertical ? parent.verticalCenter : undefined
    }

    Rectangle {
        visible: root.running
        width: 4
        height: 4
        radius: 2
        color: Theme.text

        anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
        anchors.bottomMargin: -7
        anchors.left: root.position === "left" ? parent.left : undefined
        anchors.leftMargin: -7
        anchors.right: root.position === "right" ? parent.right : undefined
        anchors.rightMargin: -7
        anchors.horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.vertical ? parent.verticalCenter : undefined
    }

    TapHandler {
        enabled: !root.isSep
        onTapped: root.clicked()
    }

    TapHandler {
        enabled: !root.isSep
        acceptedButtons: Qt.RightButton
        onTapped: root.rightClicked()
    }

    DragHandler {
        enabled: root.itemData.pinned === true
        target: null
        onActiveTranslationChanged: root.dragOffset = root.vertical ? activeTranslation.y : activeTranslation.x
        onActiveChanged: {
            if (!active) {
                root.dropped(root.dragOffset);
                root.dragOffset = 0;
            }
        }
    }

    DropArea {
        anchors.fill: parent
        enabled: root.itemData.type === "trash"
        onDropped: drop => root.filesDropped(drop.urls)
    }
}
