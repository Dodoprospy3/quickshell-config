import Quickshell
import QtQuick
import QtQuick.Layouts
import "components"

PanelWindow {
    id: root
    required property var shellState
    required property string moduleName
    required property int xPos
    required property int yPos
    property real dragStartX: 0
    property real dragStartY: 0

    visible: shellState.isFloating(moduleName)
    anchors {
        top: true
        left: true
    }
    margins {
        top: yPos
        left: xPos
    }
    implicitWidth: Math.max(160, panelRow.implicitWidth + 16)
    implicitHeight: panelRow.implicitHeight + 14
    exclusiveZone: 0
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.bgPopup
        border.color: Theme.borderOuter
        border.width: Theme.barBorderWidth

        RowLayout {
            id: panelRow
            anchors.fill: parent
            anchors.margins: 7
            spacing: 8

            Text {
                id: dragHandle
                text: "⠿"
                color: Theme.accentFoam
                font.pixelSize: 14
                DragHandler {
                    target: null
                    onActiveChanged: {
                        if (active) {
                            root.dragStartX = root.xPos
                            root.dragStartY = root.yPos
                        } else {
                            root.shellState.save()
                        }
                    }
                    onTranslationChanged: {
                        if (!active) return
                        const sw = root.screen ? root.screen.width : 0
                        const sh = root.screen ? root.screen.height : 0
                        const maxX = sw > 0 ? Math.max(0, sw - root.implicitWidth) : Infinity
                        const maxY = sh > 0 ? Math.max(root.shellState.barHeight, sh - root.implicitHeight) : Infinity
                        const nx = Math.max(0, Math.min(maxX, root.dragStartX + translation.x))
                        const ny = Math.max(root.shellState.barHeight, Math.min(maxY, root.dragStartY + translation.y))
                        root.shellState.setFloatPosition(root.moduleName, nx, ny, false)
                    }
                }
            }

            ModuleContent {
                Layout.fillWidth: true
                active: root.visible
                moduleName: root.moduleName
                shellState: root.shellState
                inFloatingPanel: true
            }

            Text {
                text: "×"
                color: Theme.critical
                font.pixelSize: 14
                font.family: Theme.fontFamily
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shellState.toggleFloating(root.moduleName)
                }
            }
        }
    }
}
