import Quickshell
import QtQuick
import qs.components
import qs.services

// Selector de emoji (Super+. como en macOS Ctrl+Cmd+Espacio). Copia con wl-copy.
FloatingWindow {
    id: win
    title: "Emoji"
    visible: AppWindows.emojiOpen
    color: Theme.windowColor
    implicitWidth: 480        // caben las seis categorías
    implicitHeight: 472
    onVisibleChanged: if (!visible) AppWindows.emojiOpen = false

    // Categorías y emoji (sin buscar por nombre: se filtra por categoría)
    readonly property var categories: [
        { name: "Caras", items: "😀😃😄😁😆😅😂🤣😊😇🙂😉😍🥰😘😋😎🤔😐😴😭😡🥳" },
        { name: "Gestos", items: "👍👎👌✌️🤞🤘👏🙌🤝🙏💪👀🧠" },
        { name: "Animales", items: "🐶🐱🐭🐹🐰🦊🐻🐼🐨🐯🦁🐮🐷🐸🐵🐔🐧🐦🦉🐝🐢🐙🐬" },
        { name: "Comida", items: "🍎🍐🍊🍋🍌🍉🍇🍓🍒🍑🥭🍍🥝🍅🥑🍕🍔🌮🍣🍜🍰☕🍺🍷" },
        { name: "Objetos", items: "⌚📱💻⌨️🖥️🖨️📷🎧🎮📚✏️📌📎🔑🔒💡🔋🧲🎁" },
        { name: "Símbolos", items: "❤️🧡💛💚💙💜🖤✅❌⚠️⭐✨🔥💯🎉🚀🌈☀️🌙" }
    ]
    property int cat: 0
    // El motor de QML no entiende \p{...}: se toman los pares UTF-16 y el selector de variación (U+FE0F).
    readonly property var chars: categories[cat].items.match(/(?:[\uD800-\uDBFF][\uDC00-\uDFFF]|[^\uD800-\uDFFF\uFE0F])\uFE0F?/g) ?? []

    function copy(ch) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy', "sh", ch]);
        win.visible = false;
    }

    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    TitleBar { window: win }

    // Contenido, bajo la barra unificada.
    Item {
        anchors { fill: parent; topMargin: Theme.sidebarTop }

        Column {
            anchors { fill: parent; margins: 14 }
            spacing: 12
            Choice {
                model: win.categories.map((c, i) => ({ value: i, text: c.name }))
                current: win.cat
                onPicked: v => win.cat = v
            }
            GridView {
                width: parent.width
                height: parent.height - 60
                clip: true
                cellWidth: 48
                cellHeight: 48
                model: win.chars
                delegate: Rectangle {
                    required property string modelData
                    width: 46; height: 46
                    radius: 8
                    color: mouse.containsMouse ? Theme.highlight : "transparent"
                    Text { anchors.centerIn: parent; text: modelData; font.pixelSize: 26; font.family: "Noto Color Emoji" }
                    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: win.copy(modelData) }
                }
            }
        }
    }

    WindowRim {}
}
