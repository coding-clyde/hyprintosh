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

    function connectWifi(ssid, password) {
        const cmd = ["nmcli", "dev", "wifi", "connect", ssid];
        if (password)
            cmd.push("password", password);
        Quickshell.execDetached(cmd);
        after.restart();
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
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                let found = "", isWifi = false;
                for (const line of text.split("\n")) {
                    const [type, state, name] = line.split(":");
                    if (state === "connected" && (type === "wifi" || type === "ethernet")) {
                        if (!found || type === "wifi") {
                            found = name;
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
