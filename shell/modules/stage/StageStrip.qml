import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services

// Franja lateral del Stage Manager: grupos de ventanas apartados.
PanelWindow {
    id: win
    property var modelData
    screen: modelData

    visible: Stage.enabled && Stage.groups.length > 0 && screen === Quickshell.screens[0]

    WlrLayershell.namespace: "hyprintosh-stage"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; bottom: true }
    margins { top: Settings.options.barHeight + 12; left: 10; bottom: 90 }
    implicitWidth: 120
    color: "transparent"
    mask: Region { item: column }

    Column {
        id: column
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        Repeater {
            model: Stage.groups

            delegate: Item {
                id: card
                required property var modelData
                width: 104
                height: 92

                // entrada y salida animadas
                opacity: 0
                scale: 0.85
                Component.onCompleted: { opacity = 1; scale = 1; }
                Behavior on opacity { NumberAnimation { duration: Theme.animationMs } }
                Behavior on scale {
                    enabled: !Settings.options.reduceMotion
                    SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.0005 }
                }

                // ventanas "apiladas" detrás
                Repeater {
                    model: Math.min(2, card.modelData.wins.length - 1)
                    Rectangle {
                        required property int index
                        anchors.fill: parent
                        anchors.leftMargin: 6 * (index + 1)
                        anchors.rightMargin: -6 * (index + 1)
                        radius: 14
                        color: Theme.glass
                        border.color: Theme.glassBorder
                        z: -index - 1
                    }
                }

                GlassSurface {
                    anchors.fill: parent
                    radius: 14
                    scale: hover.hovered ? 1.06 : 1
                    Behavior on scale {
                        enabled: !Settings.options.reduceMotion
                        SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; mass: Theme.springMass; epsilon: 0.0005 }
                    }

                    AppIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 10
                        size: 46
                        name: card.modelData.icon
                        label: card.modelData.appName
                    }
                    Label {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
                        text: card.modelData.wins.length > 1 ? card.modelData.cls + " (" + card.modelData.wins.length + ")" : card.modelData.cls
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        font.pixelSize: 11
                    }
                    HoverHandler { id: hover }
                    TapHandler { onTapped: Stage.bring(card.modelData) }
                }
            }
        }
    }
}
