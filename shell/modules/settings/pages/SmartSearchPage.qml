import Quickshell.Io
import QtQuick
import qs.components
import qs.services

// Búsqueda por contenido: carpetas indexadas, estado del índice, reindexado y borrado.
Column {
    id: page
    spacing: 16

    property string notice: ""

    function statusText() {
        if (!SmartSearch.pythonOk)
            return "No se puede ejecutar python3; instálalo para usar la búsqueda por contenido.";
        const s = SmartSearch.status;
        if (!s || !s.indexed)
            return "Aún no hay índice. Se crea al reindexar (también se reindexa solo al arrancar).";
        const when = s.lastRun ? Qt.formatDateTime(new Date(s.lastRun * 1000), "d MMM HH:mm") : "nunca";
        return s.files + " archivos (" + s.withText + " con texto) · última indexación: " + when;
    }

    function shortPath(p) {
        return p.replace(Files.home, "~");
    }

    // Comprueba que la carpeta existe antes de añadirla: el indexador ignora en silencio las que no existen.
    Process {
        id: dirCheck
        property string target: ""
        command: ["test", "-d", target]
        onExited: code => {
            if (code === 0) {
                SmartSearch.addFolder(target);
                newFolder.text = "";
                page.notice = "";
            } else {
                page.notice = "No existe la carpeta: " + target;
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Búsqueda por contenido"
            subtitle: "En Spotlight escribe ? y el texto, p. ej. ?presupuesto tipo:pdf en:informes antes:2025."
            GlassSwitch {
                checked: SmartSearch.config.enabled
                onToggled: SmartSearch.config.enabled = !SmartSearch.config.enabled
            }
        }
        SettingsRow {
            title: "Estado del índice"
            subtitle: page.statusText()
            Label { text: SmartSearch.indexing ? (SmartSearch.progress || "Indexando…") : ""; color: Theme.textSecondary }
        }
        SettingsRow {
            title: "Reindexar"
            subtitle: "Solo procesa archivos nuevos o cambiados. «Desde cero» vuelve a leer todo."
            GlassButton { text: "Reindexar"; enabled: !SmartSearch.indexing; onClicked: SmartSearch.reindex(false) }
            GlassButton { text: "Desde cero"; enabled: !SmartSearch.indexing; onClicked: SmartSearch.reindex(true) }
        }
        SettingsRow {
            title: "Borrar el índice"
            subtitle: "Elimina la base de datos de búsqueda. Tus archivos no se tocan."
            GlassButton { text: "Borrar índice"; enabled: !SmartSearch.indexing; onClicked: SmartSearch.clearIndex() }
        }
        SettingsRow {
            visible: SmartSearch.error !== ""
            title: "Aviso"
            subtitle: SmartSearch.error
        }
    }

    SettingsGroup {
        width: parent.width

        Repeater {
            model: SmartSearch.folders
            delegate: SettingsRow {
                required property string modelData
                title: page.shortPath(modelData)
                subtitle: SmartSearch.adapterFolders.indexOf(modelData) >= 0 ? "" : "Carpeta por defecto"
                GlassButton { text: "Quitar"; onClicked: SmartSearch.removeFolder(modelData) }
            }
        }

        SettingsRow {
            title: "Añadir carpeta"
            subtitle: page.notice !== "" ? page.notice : "Ruta absoluta o con ~ (p. ej. ~/Proyectos)."
            GlassField {
                id: newFolder
                width: 240
                placeholder: "~/Proyectos"
                onAccepted: addButton.clicked()
            }
            GlassButton {
                id: addButton
                text: "Añadir"
                enabled: newFolder.text.trim() !== "" && !dirCheck.running
                onClicked: {
                    let p = newFolder.text.trim();
                    if (p.startsWith("~")) p = Files.home + p.slice(1);
                    if (p.length > 1 && p.endsWith("/")) p = p.slice(0, -1);
                    dirCheck.target = p;
                    dirCheck.running = true;
                }
            }
        }
    }

    SettingsGroup {
        width: parent.width

        SettingsRow {
            title: "Reindexado automático"
            subtitle: "Cada cuántos minutos se buscan cambios."
            Choice {
                model: [{ value: 15, text: "15 min" }, { value: 30, text: "30 min" }, { value: 60, text: "1 h" }]
                current: SmartSearch.config.intervalMin
                onPicked: v => SmartSearch.config.intervalMin = v
            }
        }
        SettingsRow {
            title: "Tamaño máximo por archivo"
            subtitle: "Los archivos más grandes solo se encuentran por nombre."
            Choice {
                model: [{ value: 5, text: "5 MB" }, { value: 25, text: "25 MB" }, { value: 100, text: "100 MB" }]
                current: SmartSearch.config.maxMb
                onPicked: v => SmartSearch.config.maxMb = v
            }
        }
        SettingsRow {
            title: "Formatos"
            subtitle: "Texto, Markdown, código, HTML, docx, odt, xlsx, ods, pptx, odp, csv y PDF."
            Label {
                text: SmartSearch.status.pdftotext ? "PDF: sí" : "PDF: falta pdftotext"
                color: Theme.textSecondary
            }
        }
    }
}
