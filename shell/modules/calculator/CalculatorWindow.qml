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
    implicitHeight: 540
    onVisibleChanged: if (!visible) AppWindows.calcOpen = false

    property string expr: ""
    // Operación ya resuelta con «=»: mientras tenga texto, expr es su resultado.
    property string solved: ""
    readonly property var value: Calc.evaluate(expr)

    function press(k) {
        if (k === "=") {
            if (value !== null && isFinite(value)) { solved = expr; expr = Calc.format(value); }
            return;
        }
        // Como en macOS: tras un resultado, un número empieza de cero y un operador sigue con él.
        if (k === "C" || (solved !== "" && /^[0-9.(]$/.test(k))) expr = "";
        solved = "";
        if (k === "⌫") expr = expr.slice(0, -1);
        else if (k !== "C") expr += k;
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
                else if (/^[0-9.+\-*\/^%()=]$/.test(event.text)) win.press(event.text);
                else if (event.text === ",") win.press(".");   // coma decimal del teclado español
                else return;
                event.accepted = true;
            }
        }

        Column {
            anchors { fill: parent; margins: 16 }
            spacing: 12

            Item {
                width: parent.width
                height: 90
                Label {
                    anchors { right: parent.right; bottom: parent.bottom }
                    text: win.solved || win.expr || "0"
                    font.pixelSize: 16
                    color: Theme.textSecondary
                    elide: Text.ElideLeft
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                }
                Label {
                    anchors { right: parent.right; top: parent.top }
                    text: win.solved !== "" ? win.expr
                        : (win.value === null || win.expr === "" ? "" : (isFinite(win.value) ? "= " + Calc.format(win.value) : "No definido"))
                    font.pixelSize: 36
                    // Un resultado largo encoge en vez de perder cifras.
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 18
                    font.bold: true
                    color: Theme.text
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideLeft
                }
            }

            // Teclado como el de macOS: teclas redondas, operadores en naranja a la derecha.
            Grid {
                id: pad
                columns: 4
                spacing: 8
                width: parent.width
                readonly property real keySize: (width - 3 * spacing) / 4
                // Si la ventana es baja (mosaico), las teclas se achatan en vez de salirse.
                readonly property real keyHeight: Math.max(24, Math.min(keySize, (parent.height - 90 - 12 - 4 * spacing) / 5))
                Repeater {
                    model: ["⌫", "C", "%", "/", "7", "8", "9", "*", "4", "5", "6", "-", "1", "2", "3", "+", "(", "0", ".", "="]
                    delegate: Rectangle {
                        id: key
                        required property string modelData
                        readonly property bool operator: "/*-+=".includes(modelData)
                        readonly property bool utility: ["⌫", "C", "%"].includes(modelData)
                        width: pad.keySize
                        height: pad.keyHeight
                        radius: height / 2
                        color: operator ? "#ff9f0a" : (utility ? (Theme.dark ? "#5c5c60" : "#c7c7cc") : (Theme.dark ? "#3a3a3c" : "#e9e9eb"))

                        // Al pulsar, la tecla se aclara.
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: "white"
                            opacity: tap.pressed ? 0.28 : (hover.hovered ? 0.08 : 0)
                        }
                        Label {
                            anchors.centerIn: parent
                            text: ({ "/": "÷", "*": "×", "-": "−" })[key.modelData] ?? key.modelData
                            font.pixelSize: key.operator ? 26 : 20
                            color: key.operator ? "white" : Theme.text
                        }
                        HoverHandler { id: hover }
                        TapHandler { id: tap; onTapped: win.press(key.modelData) }
                    }
                }
            }
        }
    }

    WindowRim {}
}
