import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root

    property var shellState: null
    property bool inFloatingPanel: false
    property int count: 0
    property bool dnd: false
    property bool available: true

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function refresh() {
        if (poll.running) return
        poll.running = true
    }

    function togglePanel() {
        if (!root.available) return
        if (root.shellState) root.shellState.closePopups()
        Quickshell.execDetached(["swaync-client", "-t"])
    }

    function toggleDnd() {
        if (!root.available) return
        Quickshell.execDetached(["sh", "-c", "swaync-client -d >/dev/null 2>&1"])
        kickTimer.restart()
    }

    function hideAll() {
        if (!root.available) return
        Quickshell.execDetached(["swaync-client", "--hide-all"])
        kickTimer.restart()
    }

    function activate(mouse) {
        if (!mouse || mouse.button === undefined || mouse.button === Qt.LeftButton)
            root.togglePanel()
        else if (mouse.button === Qt.RightButton)
            root.toggleDnd()
        else if (mouse.button === Qt.MiddleButton)
            root.hideAll()
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: root.dnd ? "dnd" : "notif"
            color: root.dnd ? Theme.warn : Theme.textMuted
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: root.available ? String(root.count) : "--"
            color: !root.available
                ? Theme.textMuted
                : (root.dnd ? Theme.warn : (root.count > 0 ? Theme.accentFoam : Theme.textPrimary))
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.inFloatingPanel
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
    }

    Timer {
        interval: 2500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: kickTimer
        interval: 500
        onTriggered: root.refresh()
    }

    Process {
        id: poll
        command: ["sh", "-c", "if ! command -v swaync-client >/dev/null 2>&1; then echo MISSING; exit 0; fi; echo \"C:$(timeout 2 swaync-client -c 2>/dev/null)\"; echo \"D:$(timeout 2 swaync-client -D 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                let missing = false
                let c = 0
                let d = false
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (line === "MISSING") missing = true
                    else if (line.indexOf("C:") === 0) c = parseInt(line.slice(2), 10) || 0
                    else if (line.indexOf("D:") === 0) d = line.slice(2).trim() === "true"
                }
                root.available = !missing
                root.count = c
                root.dnd = d
            }
        }
    }
}
