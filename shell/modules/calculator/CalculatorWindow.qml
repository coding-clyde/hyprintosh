import Quickshell
import QtQuick
import qs.components
import qs.services
import "../../services/calc.js" as Calc

// Calculadora: escribe la operación o usa el teclado numérico. Sin eval (services/calc.js).
FloatingWindow {
    id: win
    title: "Calculadora"
    visible: AppWindows.calcOpen
    color: Theme.windowColor
    implicitWidth: 300
    implicitHeight: 492
    onVisibleChanged: if (!visible) AppWindows.calcOpen = false

    property string expr: ""
    readonly property var value: Calc.evaluate(expr)

    function press(k) {
        if (k === "C") { expr = ""; return; }
        if (k === "⌫") { expr = expr.slice(0, -1); return; }
        if (k === "=") { if (value !== null && isFinite(value)) expr = String(Math.round(value * 1e10) / 1e10); return; }
        expr += k;
    }

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    TitleBar { window: win }

    // Contenido, bajo la barra unificada.
    Item {
        anchors { fill: parent; topMargin: Theme.sidebarTop }

        // Teclado: dígitos y operadores, Intro = igual, Retroceso = borrar, Escape = limpiar
        FocusScope {
            anchors.fill: parent
            focus: win.visible
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.press("=");
                else if (event.key === Qt.Key_Backspace) win.press("⌫");
                else if (event.key === Qt.Key_Escape) win.press("C");
                else if (/^[0-9.+\-*\/^%()]$/.test(event.text)) win.press(event.text);
                else return;
                event.accepted = true;
            }
        }

        Column {
            anchors { fill: parent; margins: 16 }
            spacing: 12

            Item {
                width: parent.width
                height: 110
                Label {
                    anchors { right: parent.right; bottom: parent.bottom }
                    text: win.expr === "" ? "0" : win.expr
                    font.pixelSize: 16
                    color: Theme.textSecondary
                    elide: Text.ElideLeft
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                }
                Label {
                    anchors { right: parent.right; top: parent.top }
                    text: win.value !== null && isFinite(win.value) && win.expr !== "" ? "= " + String(Math.round(win.value * 1e10) / 1e10) : ""
                    font.pixelSize: 36
                    font.bold: true
                    color: Theme.text
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideLeft
                }
            }

            Grid {
                columns: 4
                spacing: 8
                width: parent.width
                Repeater {
                    model: ["C", "⌫", "%", "/", "7", "8", "9", "*", "4", "5", "6", "-", "1", "2", "3", "+", "(", "0", ".", "="]
                    delegate: GlassButton {
                        required property string modelData
                        width: (parent.width - 3 * 8) / 4
                        height: 46
                        text: modelData
                        onClicked: win.press(modelData)
                    }
                }
            }
        }
    }

    WindowRim {}
}
