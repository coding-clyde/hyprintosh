pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Estado de red leído de NetworkManager (nmcli). Requiere NetworkManager.
Singleton {
    property string connection: ""
    property bool wifi: false

    function refresh() { proc.running = true }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: Network.refresh()
    }

    Process {
        id: proc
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
                Network.connection = found;
                Network.wifi = isWifi;
            }
        }
        onExited: code => {
            if (code !== 0)
                Network.connection = "";
        }
    }
}
