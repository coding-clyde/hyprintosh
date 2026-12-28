import Quickshell
import QtQuick
import qs.services

// La barra es transparente, así que su texto se elige según lo que tiene detrás: mide la franja
// superior del fondo (tal como queda recortada en pantalla) y decide tinta blanca o negra.
Item {
    id: root

    property var screen
    readonly property string file: screen && !Wallpapers.animated ? Wallpapers.pathFor(screen.name) : ""

    readonly property bool lightBackdrop: {
        if (file === "")
            return !Wallpapers.animated && !Theme.dark;     // sin imagen: color liso del escritorio
        const c = quantizer.colors.length > 0 ? quantizer.colors[0] : null;
        return c !== null && (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.62;
    }
    readonly property color ink: lightBackdrop ? "#e0000000" : "#ffffff"
    readonly property color shadow: lightBackdrop ? "#66ffffff" : "#8c000000"

    Image {
        id: probe
        visible: false
        asynchronous: true
        source: root.file !== "" ? Files.toUrl(root.file) : ""
    }

    ColorQuantizer {
        id: quantizer
        depth: 0            // un solo color: la media de la franja
        rescaleSize: 64
        source: probe.status === Image.Ready ? probe.source : ""
        // Recorte igual al de PreserveAspectCrop: la parte de la imagen que queda bajo la barra.
        imageRect: {
            const w = probe.implicitWidth, h = probe.implicitHeight;
            if (probe.status !== Image.Ready || !root.screen || w <= 0 || h <= 0)
                return Qt.rect(0, 0, 1, 1);
            const k = Math.max(root.screen.width / w, root.screen.height / h);
            const cw = root.screen.width / k, ch = root.screen.height / k;
            return Qt.rect((w - cw) / 2, (h - ch) / 2, cw, Math.max(1, Settings.options.barHeight / k));
        }
    }
}
