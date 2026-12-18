import QtQuick
import qs.components
import qs.services
import "../../../services/actions.js" as A
import "../../../services/automations.js" as M

// Editor visual de automatizaciones: disparador, acciones (añadir, reordenar, borrar) y botón Probar.
Column {
    id: page
    spacing: 16

    property var draft: null          // copia en edición; null = no se edita nada
    property string formError: ""

    function newDraft() {
        formError = "";
        draft = { id: "", nombre: "", icono: "system-run", disparador: { tipo: "manual" }, acciones: [] };
    }
    function edit(a) { formError = ""; draft = JSON.parse(JSON.stringify(a)); }
    function patch(o) { draft = Object.assign({}, draft, o); }
    function patchTrigger(o) { draft = Object.assign({}, draft, { disparador: Object.assign({}, draft.disparador, o) }); }
    function setActions(list) { patch({ acciones: list }); }
    function setParam(i, key, value) {
        const list = draft.acciones.slice();
        list[i] = Object.assign({}, list[i], { [key]: value });
        setActions(list);
    }
    function nextOf(current, choices) {
        const vals = choices.map(c => c.value);
        return vals[(vals.indexOf(current) + 1) % vals.length];
    }
    function textOf(value, choices) {
        const c = choices.filter(x => x.value === value)[0];
        return c ? c.text : String(value);
    }

    // Al cambiar de tipo de disparador se usan los datos mínimos de ese tipo.
    function setTriggerType(tipo) {
        const base = {
            manual: { tipo: "manual" }, inicio: { tipo: "inicio" },
            hora: { tipo: "hora", hora: "09:00", dias: [1, 2, 3, 4, 5, 6, 7] },
            cargador: { tipo: "cargador", evento: "conectar" },
            wifi: { tipo: "wifi", ssid: "" }, app: { tipo: "app", clase: "" },
            dispositivo: { tipo: "dispositivo", nombre: "" }
        };
        patch({ disparador: base[tipo] });
    }

    function save() {
        const err = Automations.upsert(draft);
        if (err) formError = err;
        else draft = null;
    }

    // ---- Lista ----
    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Automatizaciones"
            subtitle: "Acciones que se ejecutan solas al cumplirse un disparador, o a mano con Probar."
            GlassButton { text: "Nueva"; onClicked: page.newDraft() }
        }
        SettingsRow {
            visible: Automations.notice !== ""
            title: "Último aviso"
            subtitle: Automations.notice
        }
        Repeater {
            model: Automations.items
            delegate: SettingsRow {
                required property var modelData
                required property int index
                title: modelData.nombre
                subtitle: (modelData.trigValid ? M.describeTrigger(modelData.disparador) : "Disparador no válido")
                    + " · " + modelData.acciones.length + " acción(es)"
                GlassButton { text: "Probar"; onClicked: Automations.runNow(modelData.id) }
                GlassButton { text: "↑"; enabled: index > 0; onClicked: Automations.move(modelData.id, -1) }
                GlassButton { text: "↓"; enabled: index < Automations.items.length - 1; onClicked: Automations.move(modelData.id, 1) }
                GlassButton { text: "Editar"; onClicked: page.edit(modelData) }
                GlassButton { text: "Borrar"; onClicked: { if (page.draft && page.draft.id === modelData.id) page.draft = null; Automations.remove(modelData.id); } }
            }
        }
        SettingsRow {
            visible: Automations.items.length === 0
            title: "Sin automatizaciones"
            subtitle: "Pulsa «Nueva» para crear la primera."
        }
    }

    // ---- Editor ----
    SettingsGroup {
        width: parent.width
        visible: page.draft !== null

        SettingsRow {
            title: "Nombre"
            GlassField {
                width: 240
                placeholder: "Ej.: Modo trabajo"
                text: page.draft ? page.draft.nombre : ""
                onCommitted: value => page.patch({ nombre: value.trim() })
            }
        }
        SettingsRow {
            title: "Disparador"
            subtitle: page.draft ? M.describeTrigger(page.draft.disparador) : ""
            GlassButton {
                text: page.draft ? M.TRIGGERS.filter(t => t.value === page.draft.disparador.tipo)[0].text : ""
                onClicked: page.setTriggerType(page.nextOf(page.draft.disparador.tipo, M.TRIGGERS))
            }
        }
        SettingsRow {
            visible: page.draft !== null && page.draft.disparador.tipo === "hora"
            title: "Hora (HH:MM)"
            GlassField {
                width: 80
                placeholder: "09:00"
                text: page.draft && page.draft.disparador.hora ? page.draft.disparador.hora : ""
                onCommitted: value => page.patchTrigger({ hora: value.trim() })
            }
            GlassField {
                width: 150
                placeholder: "Días 1-7 (1 = lun)"
                text: page.draft && page.draft.disparador.dias ? page.draft.disparador.dias.join(",") : ""
                onCommitted: value => page.patchTrigger({ dias: value.split(",").map(x => parseInt(x, 10)).filter(x => !isNaN(x)) })
            }
        }
        SettingsRow {
            visible: page.draft !== null && page.draft.disparador.tipo === "cargador"
            title: "Evento del cargador"
            GlassButton {
                text: page.draft && page.draft.disparador.evento === "desconectar" ? "Al desconectar" : "Al conectar"
                onClicked: page.patchTrigger({ evento: page.draft.disparador.evento === "desconectar" ? "conectar" : "desconectar" })
            }
        }
        SettingsRow {
            visible: page.draft !== null && page.draft.disparador.tipo === "wifi"
            title: "Nombre de la red Wi-Fi"
            GlassField {
                width: 200
                placeholder: "SSID exacto"
                text: page.draft && page.draft.disparador.ssid ? page.draft.disparador.ssid : ""
                onCommitted: value => page.patchTrigger({ ssid: value.trim() })
            }
        }
        SettingsRow {
            visible: page.draft !== null && page.draft.disparador.tipo === "app"
            title: "Clase de la ventana"
            subtitle: "La clase que muestra Hyprland (p. ej. firefox, kitty)."
            GlassField {
                width: 200
                placeholder: "firefox"
                text: page.draft && page.draft.disparador.clase ? page.draft.disparador.clase : ""
                onCommitted: value => page.patchTrigger({ clase: value.trim() })
            }
        }
        SettingsRow {
            visible: page.draft !== null && page.draft.disparador.tipo === "dispositivo"
            title: "Nombre del dispositivo"
            subtitle: "Tal como aparece en KDE Connect."
            GlassField {
                width: 200
                placeholder: "Pixel de Ana"
                text: page.draft && page.draft.disparador.nombre ? page.draft.disparador.nombre : ""
                onCommitted: value => page.patchTrigger({ nombre: value.trim() })
            }
        }

        // Acciones de la automatización
        Column {
            width: parent.width
            spacing: 8
            visible: page.draft !== null

            Repeater {
                model: page.draft ? page.draft.acciones : []
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: parent ? parent.width : 400
                    height: col.implicitHeight + 16
                    radius: 10
                    color: Theme.highlight

                    Column {
                        id: col
                        x: 12; y: 8
                        width: row.width - 24
                        spacing: 6

                        Row {
                            width: parent.width
                            spacing: 6
                            Label {
                                width: parent.width - 150
                                elide: Text.ElideRight
                                text: (row.index + 1) + ". " + A.describe(row.modelData)
                            }
                            GlassButton { text: "↑"; enabled: row.index > 0; onClicked: page.setActions(M.move(page.draft.acciones, row.index, -1)) }
                            GlassButton { text: "↓"; enabled: row.index < page.draft.acciones.length - 1; onClicked: page.setActions(M.move(page.draft.acciones, row.index, 1)) }
                            GlassButton { text: "Quitar"; onClicked: page.setActions(page.draft.acciones.filter((_, k) => k !== row.index)) }
                        }

                        Label {
                            visible: A.validate(row.modelData) !== null
                            color: "#ff453a"
                            text: A.validate(row.modelData) || ""
                        }

                        Repeater {
                            model: A.spec(row.modelData.type) ? A.spec(row.modelData.type).fields : []
                            delegate: Row {
                                id: fieldRow
                                required property var modelData
                                readonly property var act: row.modelData
                                visible: A.fieldVisible(modelData, act)
                                spacing: 8
                                height: visible ? 30 : 0

                                Label { width: 220; elide: Text.ElideRight; text: fieldRow.modelData.label; color: Theme.textSecondary; anchors.verticalCenter: parent.verticalCenter }

                                // texto y número: se confirman al terminar (Enter o salir del campo)
                                GlassField {
                                    visible: fieldRow.modelData.kind === "text" || fieldRow.modelData.kind === "number"
                                    width: 240
                                    text: fieldRow.act[fieldRow.modelData.key] !== undefined ? String(fieldRow.act[fieldRow.modelData.key]) : ""
                                    onCommitted: value => page.setParam(row.index, fieldRow.modelData.key,
                                        fieldRow.modelData.kind === "number" ? (value.trim() === "" ? value : Number(value)) : value)
                                }
                                GlassSwitch {
                                    visible: fieldRow.modelData.kind === "bool"
                                    checked: fieldRow.act[fieldRow.modelData.key] === true
                                    onToggled: page.setParam(row.index, fieldRow.modelData.key, !checked)
                                }
                                GlassButton {
                                    visible: fieldRow.modelData.kind === "choice"
                                    text: page.textOf(fieldRow.act[fieldRow.modelData.key], fieldRow.modelData.choices || [])
                                    onClicked: page.setParam(row.index, fieldRow.modelData.key,
                                        page.nextOf(fieldRow.act[fieldRow.modelData.key], fieldRow.modelData.choices || []))
                                }
                            }
                        }
                    }
                }
            }

            // Añadir acción: un botón por tipo.
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: A.types()
                    delegate: GlassButton {
                        required property string modelData
                        text: "+ " + A.spec(modelData).label
                        onClicked: page.setActions(page.draft.acciones.concat([A.defaults(modelData)]))
                    }
                }
            }
        }

        SettingsRow {
            visible: page.formError !== ""
            title: "No se puede guardar"
            subtitle: page.formError
        }
        SettingsRow {
            title: "Guardar"
            subtitle: "Las acciones se validan antes de guardar."
            GlassButton { text: "Cancelar"; onClicked: { page.draft = null; page.formError = ""; } }
            GlassButton { text: "Guardar"; onClicked: page.save() }
        }
    }
}
