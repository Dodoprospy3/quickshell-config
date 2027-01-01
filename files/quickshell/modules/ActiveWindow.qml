import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

Rectangle {
    id: root
    property string queriedTitle: ""
    property bool pendingRefresh: false
    readonly property var toplevel: Hyprland.activeToplevel
    readonly property string liveTitle: toplevel && toplevel.title ? toplevel.title : ""
    readonly property string winTitle: liveTitle.length > 0 ? liveTitle : queriedTitle
    readonly property var refreshEvents: [
        "activewindow", "activewindowv2", "windowtitle", "windowtitlev2",
        "openwindow", "closewindow", "workspace", "workspacev2",
        "focusedmon", "movewindow", "moveactive"
    ]

    function refresh() {
        if (queryProc.running) {
            pendingRefresh = true
            return
        }
        queryProc.running = true
    }

    visible: winTitle.length > 0
    implicitWidth: Math.min(260, titleText.implicitWidth)
    implicitHeight: 24
    Layout.maximumWidth: 260
    color: "transparent"

    onLiveTitleChanged: {
        if (refreshTimer) refreshTimer.restart()
    }

    Text {
        id: titleText
        anchors.fill: parent
        verticalAlignment: Text.AlignVCenter
        text: root.winTitle
        color: Theme.textSubtle
        font.pixelSize: 12
        font.family: Theme.fontFamily
        elide: Text.ElideRight
        maximumLineCount: 1
    }

    Process {
        id: queryProc
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim()
                if (!raw) {
                    root.queriedTitle = ""
                    return
                }
                try {
                    const obj = JSON.parse(raw)
                    root.queriedTitle = obj && typeof obj.title === "string" ? obj.title : ""
                } catch (e) {
                    root.queriedTitle = ""
                }
            }
        }
        onExited: {
            if (root.pendingRefresh) {
                root.pendingRefresh = false
                root.refresh()
            }
        }
    }

    Timer {
        id: refreshTimer
        interval: 100
        repeat: false
        onTriggered: root.refresh()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!event) return
            const name = String(event.name)
            if (root.refreshEvents.indexOf(name) !== -1)
                refreshTimer.restart()
        }
    }

    Component.onCompleted: refresh()
}
