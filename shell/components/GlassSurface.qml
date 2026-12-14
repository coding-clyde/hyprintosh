import QtQuick
import qs.services

// El desenfoque lo pone Hyprland (hypr/hyprintosh.lua); aquí van tinte, borde y brillo.
Rectangle {
    color: Theme.glass
    radius: Theme.radius
    border.width: 1
    border.color: Theme.glassBorder

    Behavior on color {
        ColorAnimation { duration: Theme.animationMs }
    }

    Rectangle {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: 1
            leftMargin: parent.radius
            rightMargin: parent.radius
        }
        height: 1
        color: Theme.highlight
    }
}
