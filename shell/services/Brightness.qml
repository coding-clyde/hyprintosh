pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "brightness.js" as B

// Brillo en tres niveles, el primero que funcione:
//   backlight: portátiles (brightnessctl)
//   ddc:       monitores externos por DDC/CI (ddcutil; necesita el grupo i2c y el módulo i2c-dev)
//   software:  capa negra translúcida sobre todos los monitores (DimOverlay); funciona siempre
Singleton {
    id: root

    property string backend: "none"
    property real value: 1
    property var ddcDisplays: []
    property string note: ""

    readonly property bool software: backend === "software"
    readonly property real minimum: backend === "software" ? 0.15 : (backend === "ddc" ? 0 : 0.01)
    readonly property string backendLabel: backend === "backlight" ? "Panel integrado"
        : (backend === "ddc" ? "Monitor externo (DDC/CI)" : (backend === "software" ? "Atenuación por software" : "No disponible"))

    function refresh() { if (backend === "none" || backend === "backlight") detect.running = true }

    function redetect() {
        backend = "none";
        note = "";
        detect.running = true;
    }

    function setValue(v) {
        value = Math.max(minimum, Math.min(1, v));
        if (backend === "backlight")
            Quickshell.execDetached(["brightnessctl", "-c", "backlight", "set", Math.round(value * 100) + "%"]);
        else if (backend === "ddc")
            ddcTimer.restart();            // DDC es lento: se envía al soltar
        else if (backend === "software")
            Settings.options.softwareBrightness = Math.round(value * 100) / 100;   // sin una escritura por píxel
    }

    function step(up) { setValue(value + (up ? 0.05 : -0.05)) }

    Component.onCompleted: detect.running = true

    Connections {
        target: Settings.options
        function onBrightnessSoftwareChanged() { root.redetect() }
    }

    Timer {
        id: ddcTimer
        interval: 350
        onTriggered: {
            for (const d of root.ddcDisplays)
                Quickshell.execDetached(["ddcutil", "setvcp", "10", String(Math.round(root.value * 100)),
                    "--bus", String(d.bus), "--noverify"]);
        }
    }

    function useSoftware(why) {
        backend = "software";
        note = why;
        value = Math.max(0.15, Settings.options.softwareBrightness);
    }

    Process {
        id: detect
        command: ["sh", "-c", `
            if [ "$1" = soft ]; then echo '##software'; exit 0; fi
            if command -v brightnessctl >/dev/null && brightnessctl -m -c backlight 2>/dev/null | grep -q .; then
              echo '##backlight'; brightnessctl -m -c backlight
            elif command -v ddcutil >/dev/null; then
              echo '##ddc'; ddcutil detect --brief 2>&1
            else
              echo '##none'
            fi`, "sh", Settings.options.brightnessSoftware ? "soft" : "auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                const nl = text.indexOf("\n");
                const kind = text.slice(0, nl).trim();
                const body = text.slice(nl + 1);
                if (kind === "##backlight") {
                    const r = B.parseBacklight(body);
                    if (r) { root.backend = "backlight"; root.value = r.value; root.note = ""; return; }
                    root.useSoftware("No se pudo leer el brillo del panel.");
                } else if (kind === "##ddc") {
                    const ds = B.parseDdcDetect(body);
                    if (ds.length > 0) {
                        root.ddcDisplays = ds;
                        root.backend = "ddc";
                        root.note = ds.map(d => d.name || ("i2c-" + d.bus)).join(", ");
                        read.command = ["ddcutil", "getvcp", "10", "--brief", "--bus", String(ds[0].bus)];
                        read.running = true;
                    } else {
                        root.useSoftware("ddcutil no encuentra monitores. Comprueba el módulo i2c-dev y el grupo i2c (docs/brillo.md).");
                    }
                } else if (kind === "##software") {
                    root.useSoftware("Atenuación por software activada en Ajustes.");
                } else {
                    root.useSoftware("Sin brightnessctl ni ddcutil: se usa atenuación por software.");
                }
            }
        }
    }

    Process {
        id: read
        stdout: StdioCollector {
            onStreamFinished: {
                const v = B.parseVcp(text);
                if (v !== null) root.value = v;
            }
        }
    }
}
