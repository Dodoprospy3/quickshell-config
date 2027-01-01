import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property var shellState: null
    property bool inFloatingPanel: false
    property bool localPopupOpen: false
    property real prevTotal: 0
    property real prevIdle: 0
    property int cpuPct: 0
    property bool ready: false

    readonly property bool popupOpen: shellState ? shellState.activePopup === "sysmon" : localPopupOpen

    function togglePopup() {
        if (shellState) shellState.togglePopup("sysmon")
        else localPopupOpen = !localPopupOpen
    }

    function closePopup() {
        if (shellState) shellState.closePopups("sysmon")
        else localPopupOpen = false
    }

    function activate(mouse) {
        if (mouse && mouse.button !== undefined && mouse.button !== Qt.LeftButton) return
        root.togglePopup()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: "cpu"
            color: Theme.textMuted
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: root.ready ? (root.cpuPct + "%") : "--"
            color: root.cpuPct >= 90 ? Theme.critical : (root.cpuPct >= 70 ? Theme.warn : Theme.textPrimary)
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            const firstLine = text().split("\n")[0] || ""
            const parts = firstLine.trim().split(/\s+/)
            if (parts.length < 5 || parts[0] !== "cpu") return
            let total = 0
            for (let i = 1; i < parts.length; i++)
                total += parseInt(parts[i], 10) || 0
            const idle = (parseInt(parts[4], 10) || 0) + (parseInt(parts[5], 10) || 0)
            if (root.prevTotal > 0 && total > root.prevTotal) {
                const dTotal = total - root.prevTotal
                const dIdle = idle - root.prevIdle
                root.cpuPct = Math.max(0, Math.min(100, Math.round(100 * (dTotal - dIdle) / dTotal)))
                root.ready = true
            }
            root.prevTotal = total
            root.prevIdle = idle
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: statFile.reload()
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.inFloatingPanel
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
    }

    SystemMonitorPopup {
        anchorItem: root
        open: root.popupOpen && !root.inFloatingPanel
        onCloseRequested: root.closePopup()
    }
}
