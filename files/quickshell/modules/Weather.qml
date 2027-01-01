import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root

    property var shellState: null
    property bool inFloatingPanel: false
    property bool localOpen: false
    property string condition: ""
    property string temp: ""
    property string feels: ""
    property string wind: ""
    property string humidity: ""
    property string location: ""
    property bool ready: false
    property bool failed: false

    readonly property bool open: shellState ? shellState.activePopup === "weather" : localOpen

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function toggle() {
        if (shellState) shellState.togglePopup("weather")
        else localOpen = !localOpen
    }

    function close() {
        if (shellState) shellState.closePopups("weather")
        else localOpen = false
    }

    function activate(mouse) {
        if (mouse && mouse.button !== undefined && mouse.button !== Qt.LeftButton) return
        root.toggle()
    }

    function refresh() {
        if (poll.running) return
        poll.running = true
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: root.ready ? (root.condition.length > 0 ? root.condition : "wx") : "wx"
            color: Theme.accentFoam
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: root.ready ? root.temp : (root.failed ? "--" : "…")
            color: root.ready ? Theme.textPrimary : Theme.textMuted
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.inFloatingPanel
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
    }

    Process {
        id: poll
        command: ["curl", "-s", "--max-time", "8", "https://wttr.in/?format=%l%7C%c%7C%t%7C%f%7C%w%7C%h"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim()
                if (!raw || raw.toLowerCase().indexOf("unknown location") !== -1) {
                    root.failed = true
                    root.ready = false
                    retryTimer.restart()
                    return
                }
                const parts = raw.split("|")
                if (parts.length < 4) {
                    root.failed = true
                    root.ready = false
                    retryTimer.restart()
                    return
                }
                root.location = (parts[0] || "").trim()
                root.condition = (parts[1] || "").trim()
                root.temp = (parts[2] || "").trim()
                root.feels = (parts[3] || "").trim()
                root.wind = (parts[4] || "").trim()
                root.humidity = (parts[5] || "").trim()
                root.failed = false
                root.ready = true
            }
        }
    }

    Timer {
        interval: 1800000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: retryTimer
        interval: 60000
        onTriggered: root.refresh()
    }

    PopupWindow {
        id: popup
        visible: root.open
        anchor.item: root
        anchor.rect.y: root.height + 6
        anchor.rect.x: Math.round((root.width - implicitWidth) / 2)
        anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
        implicitWidth: 220
        implicitHeight: content.implicitHeight + 18
        color: "transparent"

        HyprlandFocusGrab {
            windows: popup.anchorItem && popup.anchorItem.QsWindow.window
                ? [popup, popup.anchorItem.QsWindow.window]
                : [popup]
            active: popup.visible
            onCleared: root.close()
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.bgPopup
            border.color: Theme.borderOuter
            border.width: 1

            ColumnLayout {
                id: content
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 10
                spacing: 4

                Text {
                    text: root.ready ? (root.condition + "  " + root.temp) : "Weather unavailable"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }

                Text {
                    visible: root.ready
                    Layout.fillWidth: true
                    text: root.location
                    color: Theme.textSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }

                Rectangle {
                    visible: root.ready
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.borderSubtle
                }

                Repeater {
                    model: [
                        { label: "Feels like", value: root.feels },
                        { label: "Wind", value: root.wind },
                        { label: "Humidity", value: root.humidity }
                    ]
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 8
                        visible: root.ready && modelData.value.length > 0

                        Text {
                            Layout.preferredWidth: 70
                            text: modelData.label
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.value
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
