import QtQuick

// Imagen de fondo con fundido cruzado al cambiar de archivo.
Item {
    id: root
    property string source
    property int fillMode: Image.PreserveAspectCrop

    property string shown: ""
    onSourceChanged: next.source = source

    Image {
        id: prev
        anchors.fill: parent
        fillMode: root.fillMode
        asynchronous: true
        source: root.shown
    }
    Image {
        id: next
        anchors.fill: parent
        fillMode: root.fillMode
        asynchronous: true
        opacity: 0
        onStatusChanged: {
            if (status === Image.Ready && source !== "") fade.restart();
            else if (source === "") { root.shown = ""; }
        }
        NumberAnimation on opacity { id: fade; running: false; from: 0; to: 1; duration: 700
            onFinished: { root.shown = next.source; next.opacity = 0; } }
    }
}
