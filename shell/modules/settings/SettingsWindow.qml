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

    // Marco redondeado: la ventana es transparente y todo el contenido se recorta con esquinas de 14 px.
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
            width: 230
            height: parent.height
            color: Theme.sidebarColor

            Column {
                anchors {
                    fill: parent
                    margins: 12
                }
                spacing: 2

                Repeater {
                    model: win.pages
                    delegate: Rectangle {
                        required property int index
                        required property var modelData
                        width: parent.width
                        height: 32
                        radius: 7
                        color: SettingsApp.page === modelData.file ? Theme.accent : (hover.hovered ? Theme.highlight : "transparent")

                        Label {
                            anchors {
                                left: parent.left
                                leftMargin: 12
                                verticalCenter: parent.verticalCenter
                            }
                            text: modelData.title
                            color: SettingsApp.page === modelData.file ? "white" : Theme.text
                        }
                        HoverHandler { id: hover }
                        TapHandler { onTapped: SettingsApp.page = modelData.file }
                    }
                }
            }
        }

        Item {
            anchors {
                left: sidebar.right
                right: parent.right
                top: parent.top
                bottom: parent.bottom
            }

            Rectangle { anchors.fill: parent; color: Theme.windowBg }

            Label {
                id: header
                x: 24
                y: 18
                text: win.current.title
                font.pixelSize: 22
                font.bold: true
            }

            Flickable {
                anchors {
                    left: parent.left
                    right: parent.right
                    top: header.bottom
                    bottom: parent.bottom
                    topMargin: 14
                }
                contentWidth: width
                contentHeight: loader.height + 32
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Loader {
                    id: loader
                    x: 24
                    width: parent.width - 48
                    height: item ? item.implicitHeight : 0
                    active: win.visible
                    source: "pages/" + win.current.file
                }
            }
        }
    }

    Item {
        id: mask
        anchors.fill: frame
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "black"
        }
    }
}
