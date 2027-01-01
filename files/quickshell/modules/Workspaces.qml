import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../components"

RowLayout {
    id: root
    property var shellState: null
    property bool inFloatingPanel: false
    spacing: 2
    visible: inFloatingPanel || !shellState || !shellState.isFloating("workspaces")

    function isOccupied(wsId) {
        const list = Hyprland.workspaces && Hyprland.workspaces.values
            ? Hyprland.workspaces.values
            : []
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === wsId)
                return true
        }
        return false
    }

    Repeater {
        model: 10
        delegate: Item {
            id: wsItem
            required property int index
            readonly property int workspaceId: wsItem.index + 1
            readonly property bool active: Hyprland.focusedWorkspace
                && Hyprland.focusedWorkspace.id === wsItem.workspaceId
            readonly property bool occupied: root.isOccupied(wsItem.workspaceId)

            implicitWidth: 20
            implicitHeight: 24
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: wsItem.active ? Theme.bgHover : (wsMouse.containsMouse ? Theme.bgHover : "transparent")
                border.color: wsItem.active
                    ? Theme.accentTeal
                    : (wsItem.occupied ? "#6a707c" : Theme.borderOuter)
                border.width: 1
            }

            Text {
                anchors.centerIn: parent
                text: String(wsItem.workspaceId)
                color: wsItem.active || wsItem.occupied
                    ? Theme.textPrimary
                    : Theme.textMuted
                font.pixelSize: 12
                font.family: Theme.fontFamily
                font.weight: wsItem.active ? Font.Bold : Font.Normal
                verticalAlignment: Text.AlignVCenter
            }

            MouseArea {
                id: wsMouse
                property bool holdTriggered: false
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: wsMouse.holdTriggered = false
                onClicked: {
                    if (wsMouse.holdTriggered) {
                        wsMouse.holdTriggered = false
                        return
                    }
                    if (root.shellState) root.shellState.closePopups()
                    Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsItem.workspaceId + " })")
                }
                onPressAndHold: {
                    if (!root.inFloatingPanel && root.shellState) {
                        wsMouse.holdTriggered = true
                        root.shellState.toggleFloating("workspaces")
                    }
                }
                onWheel: function(wheel) {
                    if (!wheel || !wheel.angleDelta) return
                    if (wheel.angleDelta.y > 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'e-1' })")
                    else if (wheel.angleDelta.y < 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'e+1' })")
                }
            }
        }
    }
}
