import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property bool available: true
    property int count: 0
    property bool dnd: false
    property string statusText: ""

    function refresh() {
        if (poll.running) return
        poll.running = true
    }

    function run(command) {
        actionProc.command = ["sh", "-c", command]
        actionProc.running = true
        statusText = "working…"
    }

    function toggleDnd() {
        run("timeout 3 swaync-client -d >/dev/null 2>&1; echo done")
    }

    function openPanel() {
        Quickshell.execDetached(["swaync-client", "-op"])
    }

    function closeAll() {
        run("swaync-client -C >/dev/null 2>&1; echo done")
    }

    function hideAll() {
        run("swaync-client --hide-all >/dev/null 2>&1; echo done")
    }

    onVisibleChanged: if (visible) refresh()

    Timer {
        interval: 2500
        running: root.visible
        repeat: true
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

    Process {
        id: actionProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.statusText = ""
                root.refresh()
            }
        }
    }

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentCol.implicitHeight
        clip: true

        ColumnLayout {
            id: contentCol
            width: parent.width
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: "Notifications"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }

                Text {
                    text: "refresh"
                    color: Theme.accentFoam
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refresh()
                    }
                }
            }

            Text {
                visible: !root.available
                Layout.fillWidth: true
                text: "swaync-client is not available."
                color: Theme.critical
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                visible: root.available
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Active notifications"
                    color: Theme.textSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    Layout.fillWidth: true
                }
                Text {
                    text: String(root.count)
                    color: root.count > 0 ? Theme.accentFoam : Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
            }

            Rectangle {
                visible: root.available
                Layout.fillWidth: true
                implicitHeight: 36
                radius: Theme.radius
                color: dndMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: dndMouse.containsMouse ? Theme.accentFoam : Theme.borderSubtle
                border.width: 1

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    text: "Do not disturb"
                    color: dndMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    implicitWidth: dndLabel.implicitWidth + 18
                    implicitHeight: 22
                    radius: Theme.radius
                    color: root.dnd ? Theme.accentTeal : "transparent"
                    border.color: root.dnd ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        id: dndLabel
                        anchors.centerIn: parent
                        text: root.dnd ? "on" : "off"
                        color: root.dnd ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: dndMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleDnd()
                }
            }

            RowLayout {
                visible: root.available
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [
                        { label: "open panel", action: "open" },
                        { label: "hide all", action: "hide" },
                        { label: "close all", action: "close" }
                    ]
                    delegate: Rectangle {
                        id: actBtn
                        required property var modelData
                        readonly property bool hovered: actMouse.containsMouse

                        implicitWidth: actLabel.implicitWidth + 20
                        implicitHeight: 28
                        radius: Theme.radius
                        color: hovered ? Theme.bgHover : "transparent"
                        border.color: hovered ? Theme.accentFoam : Theme.borderOuter
                        border.width: 1

                        Text {
                            id: actLabel
                            anchors.centerIn: parent
                            text: actBtn.modelData.label
                            color: actBtn.hovered ? Theme.accentFoam : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: actMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (actBtn.modelData.action === "open") root.openPanel()
                                else if (actBtn.modelData.action === "hide") root.hideAll()
                                else root.closeAll()
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Text {
                visible: root.statusText.length > 0
                Layout.fillWidth: true
                text: root.statusText
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 2
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                Layout.fillWidth: true
                text: "Notifications are shown by SwayNotificationCenter. The bar shows the count. Click the bar item to open the panel. Right-click it to toggle do not disturb."
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }
        }
    }
}
