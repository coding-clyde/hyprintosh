import Quickshell
import QtQuick
import qs.services

// Icono de aplicación. Si el tema de iconos no lo tiene, dibuja una ficha con la inicial
// en lugar del cuadro de "sin textura".
Item {
    id: root

    property string name
    property string label
    property int size: 48
    property url fallback            // imagen propia si el tema no trae el icono

    width: size
    height: size

    function resolve() {
        if (name === "") return "";
        if (name.startsWith("/")) return "file://" + name;
        for (const n of [name, name.toLowerCase(), name.toLowerCase().replace(/\s+/g, "-")]) {
            const p = Quickshell.iconPath(n, true);
            if (p !== "") return p;
        }
        return "";
    }

    readonly property string source: resolve() || fallback.toString()

    Image {
        id: img
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        smooth: true
        mipmap: true
        visible: status === Image.Ready
    }

    Rectangle {
        anchors.fill: parent
        visible: !img.visible
        radius: root.size * 0.225
        color: {
            const s = (root.label || root.name || "?");
            let h = 0;
            for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 360;
            return Qt.hsla(h / 360, 0.45, Theme.dark ? 0.40 : 0.55, 1);
        }
        Text {
            anchors.centerIn: parent
            text: (root.label || root.name || "?").charAt(0).toUpperCase()
            color: "white"
            font.pixelSize: root.size * 0.5
            font.bold: true
            font.family: Theme.fontFamilies[0]
        }
    }
}
