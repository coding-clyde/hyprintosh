import QtQuick
import qs.components
import qs.services

// Barra lateral del Finder con las medidas del kit macOS 27: 240 de ancho, zona de semáforos de 52,
// filas de 212 (margen 14), tamaño «Large» (alto 36, radio 8) y cabeceras de sección de 43.
Rectangle {
    id: root
    required property var finder
    property bool windowActive: true
    width: Theme.sidebarWidth
    color: Theme.sidebarColor

    readonly property var iconNames: ({ "user-home": "home", "user-desktop": "desktop", "folder-documents": "doc",
        "folder-download": "download", "folder-pictures": "image", "folder-videos": "video", "folder-music": "music" })

    Stoplights {
        active: root.windowActive
        x: 20
        y: (Theme.sidebarTop - 14) / 2
    }

    component SectionHeader: Item {
        property string text
        width: parent.width
        height: 43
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
        height: Theme.sidebarRowLarge
        radius: 8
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
        anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: Theme.sidebarTop - 20 }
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
