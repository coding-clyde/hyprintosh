pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Estado y control de red mediante NetworkManager (nmcli).
Singleton {
    id: root

    property string connection: ""
    property bool wifi: false
    property bool radio: true
    property var networks: []

    function refresh() { status.running = true; radioProc.running = true }
    function scan() { list.running = true }

    function setRadio(on) {
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
        after.restart();
    }

    // Con un proceso propio para saber si falló (p. ej. contraseña mala) y decirlo en su fila.
    property string connecting: ""      // SSID en curso
    property string failed: ""          // SSID que no se pudo conectar
    property string failure: ""

    function connectWifi(ssid, password, secure) {
        if (connectProc.running)
            return;
        const cmd = ["nmcli", "dev", "wifi", "connect", ssid];
        if (password)
            cmd.push("password", password);
        connecting = ssid;
        failed = "";
        failure = "No se pudo conectar." + (password ? " Revisa la contraseña." : (secure ? " Escribe la contraseña." : ""));
        connectProc.command = cmd;
        connectProc.running = true;
    }

    Process {
        id: connectProc
        onExited: code => {
            if (code !== 0)
                root.failed = root.connecting;
            root.connecting = "";
            root.refresh();
            root.scan();
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: after
        interval: 2500
        onTriggered: { root.refresh(); root.scan(); }
    }

    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: root.radio = text.trim() === "enabled"
        }
    }

    Process {
        id: status
        // "-e no": sin escapar, el nombre (que puede llevar ":") es todo lo que sigue al segundo campo.
        command: ["nmcli", "-t", "-e", "no", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                let found = "", isWifi = false;
                for (const line of text.split("\n")) {
                    const [type, state, ...rest] = line.split(":");
                    // También "connected (externally)".
                    if (state?.startsWith("connected") && (type === "wifi" || type === "ethernet")) {
                        if (!found || type === "wifi") {
                            found = rest.join(":");
                            isWifi = type === "wifi";
                        }
                    }
                }
                root.connection = found;
                root.wifi = isWifi;
            }
        }
        onExited: code => {
            if (code !== 0)
                root.connection = "";
        }
    }

    Process {
        id: list
        command: ["nmcli", "-t", "-e", "no", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const best = {};
                for (const line of text.split("\n")) {
                    const p = line.split(":");
                    if (p.length < 4)
                        continue;
                    const ssid = p.slice(1, -2).join(":");
                    const net = { ssid, active: p[0] === "*", signal: parseInt(p[p.length - 2]) || 0, secure: p[p.length - 1] !== "" };
                    if (ssid && (!best[ssid] || net.signal > best[ssid].signal || net.active))
                        best[ssid] = net;
                }
                root.networks = Object.values(best).sort((a, b) => b.signal - a.signal);
            }
        }
    }
}
