import QtQuick
import qs.components
import qs.services

// Barra lateral del Finder con las medidas del kit macOS 27: 240 de ancho, zona de semáforos de 52,
// filas compactas de 28 y cabeceras de sección, como en la vista de lista del kit.
Rectangle {
    id: root
    required property var finder
    property bool windowActive: true
    width: Theme.sidebarWidth
    color: Theme.sidebarColor

    readonly property var iconNames: ({ "user-home": "home", "user-desktop": "desktop", "folder-documents": "doc",
        "folder-download": "download", "folder-pictures": "image", "folder-videos": "video", "folder-music": "music" })

    SidebarLights { window: root.finder }

    component SectionHeader: Item {
        property string text
        width: parent.width
        height: 34
        Label {
            anchors { left: parent.left; leftMargin: 10; bottom: parent.bottom; bottomMargin: 6 }
            text: parent.text
            font.pixelSize: 11
            font.bold: true
            color: Theme.textSecondary
        }
    }

    component SideRow: Rectangle {
        id: row
        property string icon
        property string text
        property bool selected: false
        signal tapped()
        width: parent.width
        height: 28
        radius: 7
        color: selected ? (root.windowActive ? Theme.sidebarSelection : Theme.sidebarSelectionInactive)
            : (hover.hovered ? Theme.controlFill : "transparent")
        Behavior on color { ColorAnimation { duration: 90 } }
        Squish { target: row; pressed: tap.pressed; pressGrow: 0.025; pressFlatten: 0.03 }
        Row {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 8
            Icon { name: row.icon; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
            Label { text: row.text; anchors.verticalCenter: parent.verticalCenter }
        }
        HoverHandler { id: hover }
        TapHandler { id: tap; onTapped: row.tapped() }
    }

    Column {
        anchors { fill: parent; topMargin: Theme.sidebarTop - 8; leftMargin: 10; rightMargin: 10 }
        spacing: 2

        SectionHeader { text: "Favoritos" }

        Repeater {
            model: Files.places
            delegate: SideRow {
                required property var modelData
                icon: root.iconNames[modelData.icon] || "folder"
                text: modelData.name
                selected: root.finder.path === modelData.path && !root.finder.inTrash
                onTapped: root.finder.go(modelData.path)
            }
        }

        SectionHeader { text: "Ubicaciones" }

        SideRow {
            icon: "trash"
            text: "Papelera"
            selected: root.finder.inTrash
            onTapped: root.finder.go(Files.trashDir)
        }
        SideRow {
            icon: "folder"
            text: "Sistema (/)"
            selected: root.finder.path === "/"
            onTapped: root.finder.go("/")
        }
    }
}
