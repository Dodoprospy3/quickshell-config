import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    readonly property var heights: [20, 24, 28, 32, 36]
    property string statusText: ""
    property bool pluginLoaded: true

    function refreshPlugin() {
        if (pluginProc.running) return
        pluginProc.running = true
    }

    function runHypr(lua) {
        if (hyprEval.running) return
        hyprEval.command = ["hyprctl", "eval", lua]
        hyprEval.running = true
    }

    function saveAndApply() {
        Theme.save()
        root.refreshPlugin()
        statusText = "saved. title bars update on the next Hyprland reload."
        statusTimer.restart()
    }

    function toggleTitleBars() {
        Theme.titleBars = !Theme.titleBars
        saveAndApply()
    }

    function toggleShowTitle() {
        Theme.titleBarShowTitle = !Theme.titleBarShowTitle
        saveAndApply()
    }

    function setHeight(h) {
        Theme.titleBarHeight = h
        saveAndApply()
    }

    function reloadHyprland() {
        hyprctl.command = ["hyprctl", "reload"]
        hyprctl.running = true
        statusText = "reloading Hyprland…"
        statusTimer.restart()
    }

    function fixPlugin() {
        loadPlugin.command = ["hyprctl", "plugin", "load", "/run/current-system/sw/lib/libhyprbars.so"]
        loadPlugin.running = true
        statusText = "loading hyprbars…"
        statusTimer.restart()
    }

    onVisibleChanged: if (visible) refreshPlugin()

    Timer {
        id: statusTimer
        interval: 3000
        onTriggered: root.statusText = ""
    }

    Process {
        id: pluginProc
        command: ["sh", "-c", "hyprctl plugin list 2>/dev/null | grep -q hyprbars && echo yes || echo no"]
        stdout: StdioCollector {
            onStreamFinished: root.pluginLoaded = text.trim() === "yes"
        }
    }

    Process {
        id: hyprctl
        stdout: StdioCollector { onStreamFinished: root.refreshPlugin() }
    }

    Process {
        id: loadPlugin
        stdout: StdioCollector { onStreamFinished: root.refreshPlugin() }
    }

    Process {
        id: hyprEval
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
                    text: "Windows"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }

                Text {
                    text: "reload Hyprland"
                    color: Theme.accentFoam
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.reloadHyprland()
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Title bars show only on floating windows. Tiled windows have no title bar."
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }

            Rectangle {
                visible: !root.pluginLoaded
                Layout.fillWidth: true
                implicitHeight: pluginRow.implicitHeight + 16
                radius: Theme.radius
                color: Theme.bgPopup
                border.color: Theme.critical
                border.width: 1

                RowLayout {
                    id: pluginRow
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "The title bar plugin (hyprbars) is not loaded."
                        color: Theme.critical
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }

                    Rectangle {
                        implicitWidth: fixLabel.implicitWidth + 16
                        implicitHeight: 24
                        radius: Theme.radius
                        color: fixMouse.containsMouse ? Theme.bgHover : "transparent"
                        border.color: fixMouse.containsMouse ? Theme.accentFoam : Theme.borderOuter
                        border.width: 1

                        Text {
                            id: fixLabel
                            anchors.centerIn: parent
                            text: "load now"
                            color: fixMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: fixMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.fixPlugin()
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 2
                implicitHeight: 34
                radius: Theme.radius
                color: barsMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: barsMouse.containsMouse ? Theme.accentFoam : Theme.borderSubtle
                border.width: 1

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    text: "Title bars on floating windows"
                    color: barsMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    implicitWidth: barsLabel.implicitWidth + 16
                    implicitHeight: 22
                    radius: Theme.radius
                    color: Theme.titleBars ? Theme.accentTeal : "transparent"
                    border.color: Theme.titleBars ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        id: barsLabel
                        anchors.centerIn: parent
                        text: Theme.titleBars ? "on" : "off"
                        color: Theme.titleBars ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: barsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleTitleBars()
                }
            }

            Rectangle {
                visible: Theme.titleBars
                Layout.fillWidth: true
                implicitHeight: 34
                radius: Theme.radius
                color: showMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: showMouse.containsMouse ? Theme.accentFoam : Theme.borderSubtle
                border.width: 1

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    text: "Show window title"
                    color: showMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    implicitWidth: showLabel.implicitWidth + 16
                    implicitHeight: 22
                    radius: Theme.radius
                    color: Theme.titleBarShowTitle ? Theme.accentTeal : "transparent"
                    border.color: Theme.titleBarShowTitle ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        id: showLabel
                        anchors.centerIn: parent
                        text: Theme.titleBarShowTitle ? "on" : "off"
                        color: Theme.titleBarShowTitle ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: showMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleShowTitle()
                }
            }

            Text {
                visible: Theme.titleBars
                Layout.fillWidth: true
                Layout.topMargin: 4
                text: "Title bar height"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                visible: Theme.titleBars
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.heights
                    delegate: Rectangle {
                        id: heightChip
                        required property int modelData
                        readonly property bool selected: Theme.titleBarHeight === modelData
                        readonly property bool hovered: heightMouse.containsMouse

                        implicitWidth: heightLabel.implicitWidth + 18
                        implicitHeight: 26
                        radius: Theme.radius
                        color: selected ? Theme.bgHover : "transparent"
                        border.color: selected ? Theme.accentFoam : (hovered ? Theme.accentFoam : Theme.borderOuter)
                        border.width: 1

                        Text {
                            id: heightLabel
                            anchors.centerIn: parent
                            text: heightChip.modelData + "px"
                            color: heightChip.selected ? Theme.accentFoam : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: heightMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setHeight(heightChip.modelData)
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                text: "Title bar buttons"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Text {
                Layout.fillWidth: true
                text: "Close  ×    Tile / float  ⇄    Maximize  ⛶"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Text {
                visible: root.statusText.length > 0
                Layout.fillWidth: true
                text: root.statusText
                color: Theme.accentFoam
                font.family: Theme.fontFamily
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }

            Item { Layout.preferredHeight: 4 }
        }
    }
}
