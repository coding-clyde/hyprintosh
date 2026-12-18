import QtQuick
import qs.components
import qs.services

// Nota rápida: el texto se guarda en widgets.json unos instantes después de dejar de escribir.
Column {
    id: root
    property var instance: null
    width: parent ? parent.width : 200
    spacing: 4

    Label { text: "Nota"; font.bold: true; font.pixelSize: 13 }
    TextEdit {
        id: edit
        width: parent.width
        height: root.parent ? root.parent.height - 26 : 120
        wrapMode: TextEdit.Wrap
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        selectByMouse: true
        // Se carga una vez: si la instancia se actualiza mientras se escribe, no se pisa el texto.
        Component.onCompleted: text = root.instance ? root.instance.text : ""
        onTextChanged: saveTimer.restart()
    }
    Timer {
        id: saveTimer
        interval: 700
        onTriggered: if (root.instance) WidgetStore.update(root.instance.id, { text: edit.text })
    }
}
