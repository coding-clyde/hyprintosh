import Quickshell
import QtQuick
import QtQuick.Effects
import qs.components
import qs.services

// Ventana de Ajustes del Sistema. Para añadir una página: crea pages/NombrePage.qml
// (un Column con SettingsGroup dentro) y añade una línea a "pages".
FloatingWindow {
    id: win
    title: "Ajustes"
    visible: SettingsApp.open
    color: Theme.windowColor
    implicitWidth: 900
    implicitHeight: 620

    onVisibleChanged: {
        if (!visible)
            SettingsApp.open = false;
    }

    readonly property var pages: [
        { title: "General", file: "General.qml" },
        { title: "Apariencia", file: "Appearance.qml" },
        { title: "Escritorio y Dock", file: "DesktopDock.qml" },
        { title: "Fondo de pantalla", file: "Wallpaper.qml" },
        { title: "Pantallas", file: "Displays.qml" },
        { title: "Widgets", file: "Widgets.qml" },
        { title: "Ventanas y Stage Manager", file: "Windows.qml" },
        { title: "Modos, perfiles y Snap", file: "ModesProfiles.qml" },
        { title: "Notificaciones", file: "Notifications.qml" },
        { title: "Teclado y ratón", file: "Keyboard.qml" },
        { title: "Fecha y hora", file: "DateTime.qml" },
        { title: "Usuario y equipo", file: "Computer.qml" },
        { title: "Inicio de sesión", file: "Startup.qml" },
        { title: "Apps predeterminadas", file: "DefaultApps.qml" },
        { title: "Accesibilidad", file: "Accessibility.qml" },
        { title: "Sonido", file: "Sound.qml" },
        { title: "Atajos de teclado", file: "Shortcuts.qml" },
        { title: "Bluetooth", file: "BluetoothPage.qml" },
        { title: "Red", file: "NetworkPage.qml" },
        { title: "KDE Connect", file: "KdeConnect.qml" },
        { title: "Batería", file: "BatteryPage.qml" },
        { title: "Apps de Hyprintosh", file: "Apps.qml" },
        { title: "Acerca de este sistema", file: "About.qml" }
    ]

    readonly property var current: pages.find(p => p.file === SettingsApp.page) ?? pages[0]

    // Marco redondeado: la ventana es transparente y todo el contenido se recorta con las esquinas del kit (16 px).
    // Capas, de abajo arriba: fondo → barra lateral de cristal (material Medium) → contenido opaco con borde
    // desenfocado al desplazarse → trazo fino y reflejo especular del borde.
    Item {
        id: frame
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.windowColor
        }

        Rectangle {
            id: sidebar
            width: 240
            height: parent.height
            color: Theme.sidebarColor

            Behavior on color { ColorAnimation { duration: Theme.animationMs } }

            // Brillo interior superior de la barra lateral.
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: 80
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.liquid ? Theme.innerGlow : "transparent" }
                    GradientStop { position: 1; color: "transparent" }
                }
            }

            Flickable {
                id: sideFlick
                anchors.fill: parent
                contentWidth: width
                contentHeight: sideCol.height + 24
                clip: true
                boundsBehavior: Flickable.DragAndOvershootBounds

                // Píldora de selección: viaja con un muelle y se estira en vertical al moverse.
                Rectangle {
                    id: pill
                    readonly property int index: Math.max(0, win.pages.findIndex(p => p.file === SettingsApp.page))
                    property real lastY: 0
                    x: 12
                    width: sideFlick.width - 24
                    height: 32
                    radius: 10
                    color: Theme.accent
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.22)
                    y: 12 + index * 34

                    Behavior on y {
                        enabled: !Settings.options.reduceMotion
                        SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.05 }
                    }
                    Component.onCompleted: lastY = y
                    onYChanged: {
                        pillSquish.kick(0, y - lastY);
                        lastY = y;
                    }
                    Squish { id: pillSquish; target: pill; stretchGain: 0.012; stretchMax: 0.18 }

                    Rectangle {
                        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                        height: parent.height / 2
                        radius: parent.radius - 1
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#38ffffff" }
                            GradientStop { position: 1; color: "transparent" }
                        }
                    }
                }

                Column {
                    id: sideCol
                    x: 12
                    y: 12
                    width: sideFlick.width - 24
                    spacing: 2

                    Repeater {
                        model: win.pages
                        delegate: Item {
                            id: entry
                            required property int index
                            required property var modelData
                            readonly property bool selected: SettingsApp.page === modelData.file
                            width: parent.width
                            height: 32

                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: Theme.controlFill
                                opacity: hover.hovered && !entry.selected ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Theme.animationMs / 2 } }
                            }

                            Label {
                                anchors {
                                    left: parent.left
                                    leftMargin: 12
                                    verticalCenter: parent.verticalCenter
                                }
                                text: entry.modelData.title
                                color: entry.selected ? "white" : Theme.text
                                Behavior on color { ColorAnimation { duration: Theme.animationMs / 2 } }
                            }
                            HoverHandler { id: hover }
                            TapHandler { onTapped: SettingsApp.page = entry.modelData.file }
                        }
                    }
                }
            }

            Rectangle {
                anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                width: 1
                color: Theme.separator
            }
        }

        Item {
            id: area
            anchors {
                left: sidebar.right
                right: parent.right
                top: parent.top
                bottom: parent.bottom
            }

            Rectangle { anchors.fill: parent; color: Theme.windowBg }

            Flickable {
                id: flick
                anchors.fill: parent
                contentWidth: width
                contentHeight: loader.y + loader.height + 32
                clip: true
                boundsBehavior: Flickable.DragAndOvershootBounds

                Loader {
                    id: loader
                    x: 24
                    y: 64
                    width: parent.width - 48
                    height: item ? item.implicitHeight : 0
                    active: win.visible
                    source: "pages/" + win.current.file

                    // Entrada de página: aparece subiendo con un pequeño rebote.
                    transform: Translate { id: enterShift }
                    onLoaded: {
                        flick.contentY = 0;
                        enter.restart();
                    }
                    ParallelAnimation {
                        id: enter
                        NumberAnimation {
                            target: loader; property: "opacity"; from: 0; to: 1
                            duration: Settings.options.reduceMotion ? 0 : 180; easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: enterShift; property: "y"; from: Settings.options.reduceMotion ? 0 : 16; to: 0
                            duration: Settings.options.reduceMotion ? 0 : 420
                            easing.type: Easing.OutBack; easing.overshoot: 1.7
                        }
                    }
                }
            }

            // Cabecera: el contenido que pasa por debajo se desenfoca (Scroll Edge Effect).
            ScrollEdge {
                id: edge
                source: flick
                width: parent.width
                height: 64
            }

            Label {
                id: header
                x: 24
                y: 18
                text: win.current.title
                font.pixelSize: 22
                font.bold: true
            }
        }

        // Trazo interior de la ventana (en el kit, blanco al 20 % en oscuro) y reflejo especular del borde.
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusWindow
            color: "transparent"
            border.width: 1
            border.color: Theme.windowStroke
            z: 99
            enabled: false
        }
        GlassRim {
            anchors.fill: parent
            radius: Theme.radiusWindow
            visible: Theme.liquid
            z: 100
        }
    }

    Item {
        id: mask
        anchors.fill: frame
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusWindow
            color: "black"
        }
    }
}
