import QtQuick
import qs.services

// Interruptor con pomo de cristal líquido: el pomo refracta la pista que tiene debajo.
Item {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: 44
    implicitHeight: 26

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.glassBorder
        Behavior on color { ColorAnimation { duration: Theme.animationMs } }
    }

    GlassLens {
        id: knob
        backdrop: track
        width: 30
        height: 22
        y: (root.height - height) / 2
        x: root.checked ? root.width - width - 2 : 2
        refraction: 0.9
        blur: 0.05
        tint: Theme.dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.70)
        tracking: true
        Behavior on x { NumberAnimation { duration: Theme.animationMs; easing.type: Easing.OutCubic } }
    }

    TapHandler { onTapped: root.toggled() }
}
