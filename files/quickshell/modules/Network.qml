import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property var shellState: null
    property bool inFloatingPanel: false
    property string netLabel: "net"
    property string netValue: "--"
    property bool connected: false

    function activate(mouse) {
        if (mouse && mouse.button !== undefined && mouse.button !== Qt.LeftButton) return
        if (root.shellState) root.shellState.togglePopup("sysmon")
    }

    function splitTerse(line) {
        const parts = []
        let cur = ""
        let escaped = false
        for (let i = 0; i < line.length; i++) {
            const ch = line.charAt(i)
            if (escaped) {
                cur += ch
                escaped = false
            } else if (ch === "\\") {
                escaped = true
            } else if (ch === ":") {
                parts.push(cur)
                cur = ""
            } else {
                cur += ch
            }
        }
        if (escaped) cur += "\\"
        parts.push(cur)
        return parts
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: root.netLabel
            color: Theme.textMuted
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: root.netValue
            color: root.connected ? Theme.textPrimary : Theme.critical
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    Process {
        id: poll
        command: ["sh", "-c", "nmcli -t -f TYPE,NAME connection show --active 2>/dev/null | grep -v '^loopback:' | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim()
                if (!line) {
                    root.connected = false
                    root.netLabel = "net"
                    root.netValue = "off"
                    return
                }
                const parts = root.splitTerse(line)
                const type = parts.length > 0 ? parts[0] : ""
                const name = parts.length > 1 ? parts.slice(1).join(":") : ""
                root.connected = true
                if (type.indexOf("wireless") !== -1) {
                    root.netLabel = "wifi"
                    root.netValue = name.length > 12 ? name.slice(0, 11) + "…" : name
                } else if (type.indexOf("ethernet") !== -1) {
                    root.netLabel = "eth"
                    root.netValue = "up"
                } else {
                    root.netLabel = "net"
                    root.netValue = name.length > 10 ? name.slice(0, 9) + "…" : name
                }
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!poll.running)
                poll.running = true
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.inFloatingPanel
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
    }
}
