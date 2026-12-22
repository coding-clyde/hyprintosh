import Quickshell
import Quickshell.Hyprland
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
        { title: "General", file: "General.qml", icon: "controls", tint: "#8e8e93" },
        { title: "Apariencia", file: "Appearance.qml", icon: "moon", tint: "#1c1c1e" },
        { title: "Escritorio y Dock", file: "DesktopDock.qml", icon: "desktop", tint: "#1c1c1e" },
        { title: "Fondo de pantalla", file: "Wallpaper.qml", icon: "image", tint: "#00c0e8" },
        { title: "Pantallas", file: "Displays.qml", icon: "desktop", tint: "#0088ff" },
        { title: "Widgets", file: "Widgets.qml", icon: "grid", tint: "#0088ff" },
        { title: "Ventanas y Stage Manager", file: "Windows.qml", icon: "monocle", tint: "#6155f5" },
        { title: "Modos, perfiles y Snap", file: "ModesProfiles.qml", icon: "controls", tint: "#cb30e0" },
        { title: "Notificaciones", file: "Notifications.qml", icon: "bell", tint: "#ff383c" },
        { title: "Teclado y ratón", file: "Keyboard.qml", icon: "list", tint: "#8e8e93" },
        { title: "Fecha y hora", file: "DateTime.qml", icon: "note", tint: "#ff8d28" },
        { title: "Usuario y equipo", file: "Computer.qml", icon: "home", tint: "#0088ff" },
        { title: "Inicio de sesión", file: "Startup.qml", icon: "logo", tint: "#8e8e93" },
        { title: "Apps predeterminadas", file: "DefaultApps.qml", icon: "grid", tint: "#34c759" },
        { title: "Accesibilidad", file: "Accessibility.qml", icon: "search", tint: "#0088ff" },
        { title: "Sonido", file: "Sound.qml", icon: "volume-high", tint: "#ff2d55" },
        { title: "Atajos de teclado", file: "Shortcuts.qml", icon: "terminal", tint: "#6155f5" },
        { title: "Bluetooth", file: "BluetoothPage.qml", icon: "bluetooth", tint: "#0088ff" },
        { title: "Red", file: "NetworkPage.qml", icon: "wifi", tint: "#0088ff" },
        { title: "KDE Connect", file: "KdeConnect.qml", icon: "phone", tint: "#00c3d0" },
        { title: "Batería", file: "BatteryPage.qml", icon: "battery", tint: "#34c759" },
        { title: "Apps de Hyprintosh", file: "Apps.qml", icon: "grid", tint: "#ff8d28" },
        { title: "Acerca de este sistema", file: "About.qml", icon: "doc", tint: "#8e8e93" }
    ]

    // Ventana con foco: atenúa semáforos y selección de la barra lateral (como en el Finder).
    readonly property bool focused: Hyprland.activeToplevel?.title === title

    readonly property var current: pages.find(p => p.file === SettingsApp.page) ?? pages[0]

    // Buscador de la barra lateral: filtra las secciones por nombre, sin distinguir tildes.
    property string query: ""
    function plain(s) { return s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "") }
    readonly property var shownPages: pages.filter(p => plain(p.title).includes(plain(query.trim())))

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
            width: Theme.sidebarWidth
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

            SidebarLights { window: win }

            GlassField {
                id: search
                x: 10
                y: Theme.sidebarTop - 4
                width: parent.width - 20
                radius: height / 2
                placeholder: "Buscar"
                onTextChanged: win.query = text
                onEscaped: text = ""
            }

            Flickable {
                id: sideFlick
                anchors { fill: parent; topMargin: Theme.sidebarTop + 32 }
                contentWidth: width
                contentHeight: sideCol.height + 16
                clip: true
                boundsBehavior: Flickable.DragAndOvershootBounds

                // Píldora de selección: viaja con un muelle y se estira en vertical al moverse.
                Rectangle {
                    id: pill
                    readonly property int index: win.shownPages.findIndex(p => p.file === SettingsApp.page)
                    visible: index >= 0
                    property real lastY: 0
                    x: 10
                    width: sideFlick.width - 20
                    height: 30
                    radius: 7
                    color: win.focused ? Theme.sidebarSelection : Theme.sidebarSelectionInactive
                    Behavior on color { ColorAnimation { duration: 120 } }
                    y: 4 + Math.max(0, index) * 31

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
                }

                Column {
                    id: sideCol
                    x: 10
                    y: 4
                    width: sideFlick.width - 20
                    spacing: 1

                    Repeater {
                        model: win.shownPages
                        delegate: Item {
                            id: entry
                            required property int index
                            required property var modelData
                            readonly property bool selected: SettingsApp.page === modelData.file
                            width: parent.width
                            height: 30

                            Rectangle {
                                anchors.fill: parent
                                radius: 7
                                color: Theme.controlFill
                                opacity: hover.hovered && !entry.selected ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Theme.animationMs / 2 } }
                            }

                            Rectangle {
                                x: 6
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                radius: 5
                                color: entry.modelData.tint
                                Icon { anchors.centerIn: parent; name: entry.modelData.icon; size: 13; color: "white" }
                            }
                            Label {
                                anchors {
                                    left: parent.left
                                    leftMargin: 34
                                    right: parent.right
                                    rightMargin: 4
                                    verticalCenter: parent.verticalCenter
                                }
                                elide: Text.ElideRight
                                text: entry.modelData.title
                                color: Theme.text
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
                    x: 20
                    y: Theme.sidebarTop + 12
                    width: parent.width - 40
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
                source: flick
                width: parent.width
                height: Theme.sidebarTop
            }
            DragArea { width: parent.width; height: Theme.sidebarTop; window: win }
            Label {
                x: 20
                height: Theme.sidebarTop
                verticalAlignment: Text.AlignVCenter
                text: win.current.title
                font.pixelSize: 15
                font.bold: true
            }
            Rectangle { y: Theme.sidebarTop; width: parent.width; height: 1; color: Theme.cardSeparator }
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
