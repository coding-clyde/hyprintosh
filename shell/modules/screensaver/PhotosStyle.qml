import QtQuick
import qs.services

// Carrusel de fotos con fundido cruzado y zoom lento. Sin fotos, muestra el reloj.
Item {
    id: root
    property int index: -1
    property bool frontIsA: true
    readonly property bool hasPhotos: ScreenSaver.photos.length > 0

    function showNext() {
        if (!hasPhotos) return;
        index = (index + 1) % ScreenSaver.photos.length;
        if (frontIsA) { b.source = ScreenSaver.photos[index]; }
        else { a.source = ScreenSaver.photos[index]; }
        frontIsA = !frontIsA;
    }

    Image {
        id: a
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: root.frontIsA ? 1 : 0
        scale: root.frontIsA ? 1.06 : 1.0
        Behavior on opacity { NumberAnimation { duration: 1800 } }
        Behavior on scale { NumberAnimation { duration: 12000 } }
    }
    Image {
        id: b
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: root.frontIsA ? 0 : 1
        scale: root.frontIsA ? 1.0 : 1.06
        Behavior on opacity { NumberAnimation { duration: 1800 } }
        Behavior on scale { NumberAnimation { duration: 12000 } }
    }

    Timer {
        interval: 8000
        running: root.hasPhotos
        repeat: true
        triggeredOnStart: true
        onTriggered: root.showNext()
    }

    Loader {
        anchors.fill: parent
        active: !root.hasPhotos
        source: "ClockStyle.qml"
    }
}
