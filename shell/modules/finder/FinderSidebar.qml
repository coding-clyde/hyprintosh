import QtQuick
import qs.components
import qs.services

Rectangle {
    id: root
    required property var finder
    color: Theme.sidebarColor

    readonly property var iconNames: ({ "user-home": "home", "user-desktop": "desktop", "folder-documents": "doc",
        "folder-download": "download", "folder-pictures": "image", "folder-videos": "video", "folder-music": "music" })

    Column {
        anchors { fill: parent; margins: 10; topMargin: 14 }
        spacing: 2

        Label { text: "Favoritos"; font.pixelSize: 11; font.bold: true; color: Theme.textSecondary; leftPadding: 8; bottomPadding: 4 }

        Repeater {
            model: Files.places
            delegate: Rectangle {
                required property var modelData
                width: parent.width
                height: 30
                radius: 7
                color: root.finder.path === modelData.path && !root.finder.inTrash ? Theme.highlight : "transparent"
                Row {
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    Icon { name: root.iconNames[modelData.icon] || "folder"; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                    Label { text: modelData.name; anchors.verticalCenter: parent.verticalCenter }
                }
                TapHandler { onTapped: root.finder.go(modelData.path) }
            }
        }

        Item { width: 1; height: 10 }
        Label { text: "Ubicaciones"; font.pixelSize: 11; font.bold: true; color: Theme.textSecondary; leftPadding: 8; bottomPadding: 4 }

        Rectangle {
            width: parent.width
            height: 30
            radius: 7
            color: root.finder.inTrash ? Theme.highlight : "transparent"
            Row {
                anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 8
                Icon { name: "trash"; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                Label { text: "Papelera"; anchors.verticalCenter: parent.verticalCenter }
            }
            TapHandler { onTapped: root.finder.go(Files.trashDir) }
        }

        Rectangle {
            width: parent.width
            height: 30
            radius: 7
            color: root.finder.path === "/" ? Theme.highlight : "transparent"
            Row {
                anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 8
                Icon { name: "folder"; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                Label { text: "Sistema (/)"; anchors.verticalCenter: parent.verticalCenter }
            }
            TapHandler { onTapped: root.finder.go("/") }
        }
    }
}
