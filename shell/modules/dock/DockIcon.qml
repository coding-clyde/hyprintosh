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
    readonly property bool isMini: itemData.type === "mini"
    readonly property bool isTrash: itemData.type === "trash"
    readonly property bool isBuiltin: itemData.type === "finder" || itemData.type === "launchpad" || isTrash
    readonly property real step: isSep ? 14 : size * mag

    property real mag: isSep ? 1 : target
    Behavior on mag {
        NumberAnimation { duration: 70 }
    }

    readonly property string iconName: itemData.type === "finder" ? Files.appIcon
        : (itemData.entry ? itemData.entry.icon : (itemData.icon ?? "application-x-executable"))
    // Nombre de la app: su inicial se dibuja si el tema no tiene el icono.
    readonly property string appName: itemData.entry?.name || itemData.name || iconName
    // Número de ventanas abiertas (sin contar las minimizadas): un punto por ventana, hasta 3.
    readonly property int windowCount: itemData.type === "app" || itemData.type === "finder" ? (itemData.windows ? itemData.windows.length : 0) : 0
    readonly property int dots: Math.min(windowCount, 3)

    width: vertical ? size : step
    height: vertical ? step : size

    // Salto al abrir una aplicación (como el Dock de macOS).
    property real hop: 0
    SequentialAnimation {
        id: bounce
        loops: 2
        NumberAnimation { target: root; property: "hop"; to: root.size * 0.45; duration: 230; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "hop"; to: 0; duration: 230; easing.type: Easing.InQuad }
    }
    onClicked: {
        if (!Settings.options.reduceMotion && itemData.type === "app" && windowCount === 0)
            bounce.restart();
    }

    transform: Translate {
        x: root.vertical ? (root.position === "left" ? root.hop : -root.hop) : root.dragOffset
        y: root.vertical ? root.dragOffset : -root.hop
    }

    // Pulsar el icono lo encoge un poco y rebota al soltar; el punto fijo es el borde pegado al Dock.
    Squish {
        target: root
        pressed: tap.pressed
        pressGrow: -0.07
        pressFlatten: 0
        originX: root.position === "left" ? 0 : (root.position === "right" ? root.width : root.width / 2)
        originY: root.position === "bottom" ? root.height : root.height / 2
    }

    // Separador: una línea fina entre secciones del Dock.
    Rectangle {
        visible: root.isSep
        anchors.centerIn: parent
        width: root.vertical ? root.size * 0.6 : 1
        height: root.vertical ? 1 : root.size * 0.6
        color: Theme.glassBorder
    }

    // Iconos propios (assets/app-icons): Finder, Launchpad y papelera llena o vacía.
    // Tamaño fijo y escala: así la imagen no se vuelve a generar en cada fotograma de la ampliación.
    Image {
        visible: root.isBuiltin
        source: root.itemData.type === "finder"
            ? (Quickshell.iconPath(Files.appIcon, true) || Quickshell.iconPath("system-file-manager", true)
               || Qt.resolvedUrl("../../assets/app-icons/finder.svg"))
            : root.isTrash ? Qt.resolvedUrl(Trash.full ? "../../assets/app-icons/trash-full.svg" : "../../assets/app-icons/trash-empty.svg")
            : Qt.resolvedUrl("../../assets/app-icons/launchpad.svg")
        width: root.size
        height: width
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        smooth: true
        mipmap: true
        scale: root.mag
        transformOrigin: root.position === "bottom" ? Item.Bottom : (root.position === "left" ? Item.Left : Item.Right)
        anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
        anchors.left: root.position === "left" ? parent.left : undefined
        anchors.right: root.position === "right" ? parent.right : undefined
        anchors.horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.vertical ? parent.verticalCenter : undefined
    }

    // Ventana minimizada: tarjeta con el título y el icono de la app abajo a la derecha.
    Rectangle {
        id: card
        visible: root.isMini
        width: root.size
        height: width
        radius: root.size * 0.22
        color: Theme.card
        border.width: 1
        border.color: Theme.glassBorder
        scale: root.mag
        transformOrigin: root.position === "bottom" ? Item.Bottom : (root.position === "left" ? Item.Left : Item.Right)
        anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
        anchors.left: root.position === "left" ? parent.left : undefined
        anchors.right: root.position === "right" ? parent.right : undefined
        anchors.horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.vertical ? parent.verticalCenter : undefined

        Text {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
            text: root.itemData.window ? root.itemData.window.title : ""
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            font.pixelSize: Math.max(8, root.size * 0.13)
            color: Theme.text
            opacity: 0.85
        }
        AppIcon {
            width: root.size * 0.42
            height: width
            size: width
            name: root.iconName
            label: root.appName
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: 3; bottomMargin: 3 }
        }
    }

    AppIcon {
        visible: !root.isSep && !root.isBuiltin && !root.isMini
        size: root.size
        scale: root.mag
        transformOrigin: root.position === "bottom" ? Item.Bottom : (root.position === "left" ? Item.Left : Item.Right)
        name: root.iconName
        label: root.appName

        anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
        anchors.left: root.position === "left" ? parent.left : undefined
        anchors.right: root.position === "right" ? parent.right : undefined
        anchors.horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.vertical ? parent.verticalCenter : undefined
    }

    // Puntos de ventanas abiertas: uno por ventana, hasta tres.
    Grid {
        visible: root.dots > 0
        columns: root.vertical ? 1 : root.dots
        rows: root.vertical ? root.dots : 1
        spacing: 3

        // 3 px de hueco bajo el icono y 4 px de punto: queda dentro de la banda de 11 px del Dock.
        anchors.bottom: root.position === "bottom" ? parent.bottom : undefined
        anchors.bottomMargin: -7
        anchors.left: root.position === "left" ? parent.left : undefined
        anchors.leftMargin: -7
        anchors.right: root.position === "right" ? parent.right : undefined
        anchors.rightMargin: -7
        anchors.horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.vertical ? parent.verticalCenter : undefined

        Repeater {
            model: root.dots
            delegate: Rectangle {
                width: 4
                height: 4
                radius: 2
                color: Theme.dockDot
            }
        }
    }

    TapHandler {
        id: tap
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
        enabled: root.isTrash
        onDropped: drop => root.filesDropped(drop.urls)
    }
}
