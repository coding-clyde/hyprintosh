import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: Spotlight.open && screen.name === Hyprland.focusedMonitor?.name

    WlrLayershell.namespace: "hyprintosh-spotlight"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    onVisibleChanged: {
        if (visible)
            input.forceActiveFocus();
    }

    // Clic fuera cierra.
    MouseArea {
        anchors.fill: parent
        onClicked: Spotlight.close()
    }

    GlassSurface {
        id: box
        width: 680
        height: 60 + (list.count > 0 ? list.height + 8 : 0)
        radius: 20
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2

        MouseArea { anchors.fill: parent }   // evita que el clic llegue al fondo

        TextInput {
            id: input
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: 22
                rightMargin: 22
            }
            height: 60
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text
            selectionColor: Theme.accent
            font.families: Theme.fontFamilies
            font.pixelSize: 22
            clip: true
            text: Spotlight.query
            onTextChanged: Spotlight.query = text

            Label {
                visible: input.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: "Spotlight"
                font.pixelSize: 22
                color: Theme.textSecondary
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    Spotlight.close();
                } else if (event.key === Qt.Key_Down || (event.key === Qt.Key_N && event.modifiers & Qt.ControlModifier)
                           || event.key === Qt.Key_Tab) {
                    Spotlight.move(1);
                } else if (event.key === Qt.Key_Up || (event.key === Qt.Key_P && event.modifiers & Qt.ControlModifier)
                           || event.key === Qt.Key_Backtab) {
                    Spotlight.move(-1);
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    Spotlight.activate(Spotlight.results[Spotlight.selected]);
                } else {
                    return;
                }
                event.accepted = true;
            }
        }

        Rectangle {
            visible: list.count > 0
            anchors {
                left: parent.left
                right: parent.right
                top: input.bottom
                leftMargin: 14
                rightMargin: 14
            }
            height: 1
            color: Theme.glassBorder
        }

        ListView {
            id: list
            anchors {
                left: parent.left
                right: parent.right
                top: input.bottom
                topMargin: 6
                leftMargin: 10
                rightMargin: 10
            }
            height: Math.min(contentHeight, 430)
            clip: true
            model: Spotlight.results
            currentIndex: Spotlight.selected
            boundsBehavior: Flickable.StopAtBounds
            highlightFollowsCurrentItem: false
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: Column {
                id: row
                required property int index
                required property var modelData
                readonly property bool header: index === 0 || Spotlight.results[index - 1].section !== modelData.section
                width: list.width

                Label {
                    visible: row.header
                    height: row.header ? 26 : 0
                    leftMargin: 10
                    verticalAlignment: Text.AlignBottom
                    text: row.modelData.section
                    font.pixelSize: 11
                    font.bold: true
                    color: Theme.textSecondary
                }

                Rectangle {
                    width: parent.width
                    height: 44
                    radius: 10
                    color: row.index === Spotlight.selected ? Theme.accent : "transparent"

                    Image {
                        id: icon
                        anchors {
                            left: parent.left
                            leftMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        width: 28
                        height: 28
                        sourceSize: Qt.size(56, 56)
                        source: row.modelData.icon.startsWith("/") ? "file://" + row.modelData.icon
                                                                  : Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                    }

                    Label {
                        anchors {
                            left: icon.right
                            leftMargin: 12
                            right: sub.left
                            rightMargin: 12
                            verticalCenter: parent.verticalCenter
                        }
                        text: row.modelData.title
                        elide: Text.ElideRight
                        font.pixelSize: 15
                        color: row.index === Spotlight.selected ? "white" : Theme.text
                    }

                    Label {
                        id: sub
                        anchors {
                            right: parent.right
                            rightMargin: 12
                            verticalCenter: parent.verticalCenter
                        }
                        width: Math.min(implicitWidth, 220)
                        horizontalAlignment: Text.AlignRight
                        text: row.modelData.subtitle
                        elide: Text.ElideLeft
                        font.pixelSize: 12
                        color: row.index === Spotlight.selected ? "#d0ffffff" : Theme.textSecondary
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: Spotlight.selected = row.index
                        onClicked: Spotlight.activate(row.modelData)
                    }
                }
            }
        }
    }
}
