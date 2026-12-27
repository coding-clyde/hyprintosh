import QtQuick
import qs.components
import qs.services

// «Reproduciendo»: título, artista y controles del reproductor MPRIS activo.
CCModule {
    id: root

    spacing: 6

    component Control: Item {
        id: control
        property string icon
        signal clicked()
        width: 30
        height: 28
        Icon {
            anchors.centerIn: parent
            name: control.icon
            size: 17
            opacity: Media.player ? 1 : 0.35
        }
        Squish { target: control; pressed: tap.pressed }
        TapHandler { id: tap; enabled: Media.player !== null; onTapped: control.clicked() }
    }

    Rectangle {
        width: 36
        height: 36
        radius: 8
        color: Theme.controlFillHover
        Icon { anchors.centerIn: parent; name: "music"; size: 18; color: Theme.textSecondary }
    }
    Label {
        width: parent.width
        elide: Text.ElideRight
        font.bold: true
        font.pixelSize: 12
        text: Media.player ? (Media.player.trackTitle || "Sin título") : "Sin reproducción"
    }
    Label {
        width: parent.width
        elide: Text.ElideRight
        text: Media.player ? Media.player.trackArtist : ""
        color: Theme.textSecondary
        font.pixelSize: 11
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12
        Control { icon: "backward"; onClicked: Media.previous() }
        Control { icon: Media.player && Media.player.isPlaying ? "pause" : "play"; onClicked: Media.toggle() }
        Control { icon: "forward"; onClicked: Media.next() }
    }
}
