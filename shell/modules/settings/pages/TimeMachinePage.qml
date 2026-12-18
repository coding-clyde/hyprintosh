import QtQuick
import qs.components
import qs.services

// Time Machine: destino, orígenes, exclusiones y frecuencia de las copias incrementales.
Column {
    spacing: 16

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Copias automáticas"
            subtitle: "Solo se copia si el destino está conectado y montado en otro disco."
            GlassSwitch {
                checked: TimeMachine.options.enabled
                onToggled: TimeMachine.options.enabled = !TimeMachine.options.enabled
            }
        }
        SettingsRow {
            title: "Frecuencia"
            subtitle: "Cada cuánto copiar cuando las copias automáticas están activas."
            Choice {
                model: [{ value: 1, text: "1 h" }, { value: 4, text: "4 h" }, { value: 12, text: "12 h" }, { value: 24, text: "24 h" }]
                current: TimeMachine.options.intervalHours
                onPicked: value => TimeMachine.options.intervalHours = value
            }
        }
        SettingsRow {
            title: "Espacio libre mínimo"
            subtitle: "Si el destino tiene menos, la copia no empieza."
            Choice {
                model: [{ value: 1, text: "1 GiB" }, { value: 2, text: "2 GiB" }, { value: 5, text: "5 GiB" }, { value: 10, text: "10 GiB" }]
                current: TimeMachine.options.minFreeGiB
                onPicked: value => TimeMachine.options.minFreeGiB = value
            }
        }
        SettingsRow {
            title: "Última copia"
            subtitle: TimeMachine.options.lastStatus !== "" ? TimeMachine.options.lastStatus : "Todavía no se ha hecho ninguna."
            GlassButton { text: "Copiar ahora"; enabled: !TimeMachine.busy && TimeMachine.options.dest !== ""; onClicked: TimeMachine.copyNow(false) }
            GlassButton { text: "Abrir"; onClicked: TimeMachine.open = true }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Carpeta de destino"
            subtitle: TimeMachine.options.dest !== "" ? "Las copias van a " + TimeMachine.options.dest + "/hyprintosh-backup" : "Sin elegir. Usa un disco distinto del sistema."
            GlassField {
                id: destField
                width: 240
                placeholder: "/ruta/al/disco"
                text: TimeMachine.options.dest
                onAccepted: TimeMachine.setDest(text)
            }
            GlassButton { text: "Guardar"; onClicked: TimeMachine.setDest(destField.text) }
        }
        SettingsRow {
            title: "Discos extraíbles"
            subtitle: TimeMachine.disks.length > 0 ? "Elige uno para usarlo como destino." : "Pulsa «Buscar» para listar los discos conectados."
            GlassButton { text: "Buscar"; enabled: !TimeMachine.busy; onClicked: TimeMachine.refreshDisks() }
        }
        Repeater {
            model: TimeMachine.disks
            delegate: SettingsRow {
                required property var modelData
                title: modelData.label + " (" + modelData.size + ", " + modelData.fstype + ")"
                subtitle: modelData.mountpoint + (modelData.supported ? "" : " · formato no admitido (usa ext4, btrfs o xfs)")
                GlassButton {
                    text: "Usar"
                    enabled: modelData.supported
                    onClicked: { TimeMachine.setDest(modelData.mountpoint); destField.text = modelData.mountpoint; }
                }
            }
        }
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: TimeMachine.options.sources
            delegate: SettingsRow {
                required property string modelData
                title: modelData
                subtitle: "Carpeta de origen"
                GlassButton { text: "Quitar"; onClicked: TimeMachine.removeSource(modelData) }
            }
        }
        SettingsRow {
            title: "Añadir origen"
            subtitle: "Ruta absoluta. Por defecto se copia tu carpeta personal."
            GlassField { id: srcField; width: 240; placeholder: "/ruta/a/copiar"; onAccepted: if (TimeMachine.addSource(text)) text = "" }
            GlassButton { text: "Añadir"; onClicked: if (TimeMachine.addSource(srcField.text)) srcField.text = "" }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Exclusiones"
            subtitle: "Patrones separados por comas. Sin «/» se aplican en cualquier carpeta; con «/» van anclados a la raíz de la copia (usa **/ delante). Por defecto: cachés y papeleras."
            GlassField {
                id: exField
                width: 300
                placeholder: "cache, node_modules, **/.local/share/Trash"
                text: TimeMachine.options.excludes.join(", ")
                onAccepted: TimeMachine.setExcludes(text)
            }
            GlassButton { text: "Guardar"; onClicked: TimeMachine.setExcludes(exField.text) }
            GlassButton { text: "Restablecer"; onClicked: { TimeMachine.resetExcludes(); exField.text = TimeMachine.options.excludes.join(", "); } }
        }
        SettingsRow {
            title: "Retención"
            subtitle: "Se conservan las últimas 24 copias horarias, 14 diarias, 8 semanales y 12 mensuales. La más reciente nunca se borra."
            Label { text: "Fija"; color: Theme.textSecondary }
        }
    }
}
