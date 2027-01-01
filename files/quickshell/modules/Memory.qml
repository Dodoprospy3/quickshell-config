import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property var shellState: null
    property bool inFloatingPanel: false
    property real usedGb: 0
    property int memPct: 0
    property bool ready: false

    function activate(mouse) {
        if (mouse && mouse.button !== undefined && mouse.button !== Qt.LeftButton) return
        if (root.shellState) root.shellState.togglePopup("sysmon")
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: "mem"
            color: Theme.textMuted
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: root.ready ? (root.usedGb.toFixed(1) + "g") : "--"
            color: root.memPct >= 90 ? Theme.critical : (root.memPct >= 75 ? Theme.warn : Theme.textPrimary)
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            const lines = text().split("\n")
            let totalKb = 0
            let availKb = 0
            for (let i = 0; i < lines.length; i++) {
                const line = lines[i]
                if (line.indexOf("MemTotal:") === 0)
                    totalKb = parseInt(line.replace(/[^0-9]/g, ""), 10) || 0
                else if (line.indexOf("MemAvailable:") === 0)
                    availKb = parseInt(line.replace(/[^0-9]/g, ""), 10) || 0
            }
            if (totalKb > 0) {
                const usedKb = Math.max(0, totalKb - availKb)
                root.usedGb = usedKb / (1024 * 1024)
                root.memPct = Math.round(100 * usedKb / totalKb)
                root.ready = true
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: memFile.reload()
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.inFloatingPanel
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
    }
}
