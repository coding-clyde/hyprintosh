import Quickshell.Services.UPower
import QtQuick
import qs.components
import qs.services
import "../../../services/power.js" as P

Column {
    id: page
    spacing: 16

    readonly property var battery: UPower.displayDevice
    readonly property bool present: battery !== null && battery.isPresent
    readonly property var topProcs: ActivityMonitor.procs.slice().sort((a, b) => b.cpu - a.cpu).slice(0, 8)

    function duration(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        const h = Math.floor(seconds / 3600), m = Math.round((seconds % 3600) / 60);
        return h + " h " + m + " min";
    }

    Label {
        visible: !page.present
        text: "Este equipo no tiene batería."
        color: Theme.textSecondary
    }

    SettingsGroup {
        width: parent.width
        visible: page.present

        SettingsRow {
            title: "Carga"
            Label { text: page.present ? Math.round(page.battery.percentage * 100) + "%" : "" }
        }

        SettingsRow {
            title: page.present && page.battery.state === UPowerDeviceState.Charging ? "Tiempo hasta la carga completa" : "Tiempo restante"
            visible: text !== ""
            readonly property string text: page.present
                ? page.duration(page.battery.state === UPowerDeviceState.Charging ? page.battery.timeToFull : page.battery.timeToEmpty) : ""
            Label { text: parent.parent.text }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Modo de energía"
            subtitle: "Requiere power-profiles-daemon."
            Choice {
                model: [
                    { value: PowerProfile.PowerSaver, text: "Ahorro" },
                    { value: PowerProfile.Balanced, text: "Equilibrado" },
                    { value: PowerProfile.Performance, text: "Rendimiento" }
                ]
                current: PowerProfiles.profile
                onPicked: value => PowerProfiles.profile = value
            }
        }
    }

    // ---- Energía avanzada (sysfs, ver shell/services/Power.qml) ----

    SettingsGroup {
        width: parent.width
        visible: Power.bat !== null

        SettingsRow {
            title: "Salud de la batería"
            subtitle: "Capacidad máxima actual frente a la de diseño."
            Label {
                text: Power.bat && Power.bat.healthPct !== null
                      ? Power.bat.healthPct + " % · " + Power.bat.healthLabel : "Sin datos"
            }
        }
        SettingsRow {
            title: "Ciclos de carga"
            Label { text: Power.bat && Power.bat.cycles !== null ? String(Power.bat.cycles) : "No disponible" }
        }
        SettingsRow {
            title: "Potencia"
            subtitle: Power.estimateText !== "" ? "Estimación: " + Power.estimateText : ""
            Label { text: Power.bat && Power.bat.powerW !== null ? Power.bat.powerW.toFixed(1) + " W" : "No disponible" }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Límite de carga"
            subtitle: Power.bat && Power.bat.threshold !== null
                ? "Terminar la carga en este porcentaje. Pide contraseña (pkexec)."
                : "Este equipo no expone charge_control_end_threshold."
            Choice {
                visible: Power.bat !== null && Power.bat.threshold !== null
                model: [{ value: 60, text: "60 %" }, { value: 80, text: "80 %" }, { value: 90, text: "90 %" }, { value: 100, text: "100 %" }]
                current: Power.bat ? Power.bat.threshold : 100
                onPicked: value => Power.setThreshold(value)
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Ahorro automático al bajar de"
            subtitle: "Cambia a ahorro de energía una vez al cruzar el umbral con batería."
            Choice {
                model: [{ value: 0, text: "Nunca" }, { value: 15, text: "15 %" }, { value: 20, text: "20 %" }, { value: 30, text: "30 %" }]
                current: Power.config.savePct
                onPicked: value => Power.config.savePct = value
            }
        }
        SettingsRow {
            title: "Rendimiento al enchufar"
            subtitle: "Cambia a rendimiento al conectar el cargador."
            GlassSwitch {
                checked: Power.config.perfOnPlug
                onToggled: Power.config.perfOnPlug = !Power.config.perfOnPlug
            }
        }
        SettingsRow {
            title: "Avisos al 20, 10 y 5 %"
            GlassSwitch {
                checked: Power.config.alerts
                onToggled: Power.config.alerts = !Power.config.alerts
            }
        }
        SettingsRow {
            title: "Acción crítica"
            subtitle: "Se ejecuta una vez al llegar al umbral crítico con batería."
            Choice {
                model: [{ value: 3, text: "3 %" }, { value: 5, text: "5 %" }]
                current: Power.config.critPct
                onPicked: value => Power.config.critPct = value
            }
            Choice {
                model: [{ value: "notify", text: "Solo avisar" }, { value: "suspend", text: "Suspender" }, { value: "poweroff", text: "Apagar" }, { value: "none", text: "Nada" }]
                current: Power.config.criticalAction
                onPicked: value => Power.config.criticalAction = value
            }
        }
    }

    Label {
        width: parent.width
        visible: Power.notice !== ""
        wrapMode: Text.WordWrap
        color: Theme.textSecondary
        font.pixelSize: 12
        text: Power.notice
    }

    SettingsGroup {
        width: parent.width
        visible: Power.bat !== null

        Label { text: "Historial (24 h)"; font.bold: true; font.pixelSize: 13 }

        Canvas {
            id: chart
            width: parent.width
            height: 140
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = Theme.glassBorder;
                ctx.lineWidth = 1;
                for (const g of [0.25, 0.5, 0.75]) {
                    ctx.beginPath();
                    ctx.moveTo(0, height * g);
                    ctx.lineTo(width, height * g);
                    ctx.stroke();
                }
                const pts = P.chartPoints(Power.config.history, Date.now(), 86400000, width, height);
                if (pts.length < 2) return;
                ctx.strokeStyle = Theme.accent;
                ctx.lineWidth = 2;
                ctx.beginPath();
                pts.forEach((p, i) => i === 0 ? ctx.moveTo(p.x, p.y) : ctx.lineTo(p.x, p.y));
                ctx.stroke();
            }
        }
        Label {
            visible: Power.config.history.length < 2
            color: Theme.textSecondary
            font.pixelSize: 12
            text: "Aún no hay suficientes muestras (una cada 5 min)."
        }
        Connections {
            target: Power.config
            function onHistoryChanged() { chart.requestPaint(); }
        }
        Timer { interval: 60000; running: true; repeat: true; onTriggered: chart.requestPaint() }
    }

    SettingsGroup {
        width: parent.width

        Label { text: "Procesos que más consumen"; font.bold: true; font.pixelSize: 13 }
        Label {
            visible: !ActivityMonitor.open
            wrapMode: Text.WordWrap
            color: Theme.textSecondary
            font.pixelSize: 12
            text: "La lista se actualiza mientras el monitor de actividad está abierto."
        }
        GlassButton {
            visible: !ActivityMonitor.open
            text: "Abrir monitor de actividad"
            onClicked: ActivityMonitor.open = true
        }
        Repeater {
            model: page.topProcs
            SettingsRow {
                required property var modelData
                title: modelData.name
                subtitle: "PID " + modelData.pid
                Label { text: modelData.cpu.toFixed(1) + " %" }
            }
        }
    }
}
