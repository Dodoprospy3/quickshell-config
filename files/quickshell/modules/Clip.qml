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
    property var entries: []

    readonly property bool open: shellState ? shellState.activePopup === "clip" : localOpen
    readonly property string cachePath: Quickshell.env("HOME") + "/.cache/quickshell/clipboard.json"
    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/quickshell/scripts/clip-add.py"

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function toggle() {
        if (shellState) shellState.togglePopup("clip")
        else localOpen = !localOpen
    }

    function close() {
        if (shellState) shellState.closePopups("clip")
        else localOpen = false
    }

    function activate(mouse) {
        if (mouse && mouse.button !== undefined && mouse.button !== Qt.LeftButton) return
        root.toggle()
    }

    function copyEntry(text) {
        Quickshell.execDetached(["wl-copy", String(text)])
        root.close()
    }

    function clearHistory() {
        clearProc.running = true
    }

    function loadHistory() {
        clipFile.reload()
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: "clip"
            color: Theme.textMuted
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: root.entries.length > 0 ? String(root.entries.length) : "--"
            color: root.entries.length > 0 ? Theme.textPrimary : Theme.textMuted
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

    // Keep the history fresh while the popup is open.
    Timer {
        interval: 1200
        running: root.open
        repeat: true
        onTriggered: root.loadHistory()
    }

    // Watch the Wayland clipboard and append new text entries.
    Process {
        id: watcher
        running: true
        command: ["wl-paste", "--watch", "python3", root.scriptPath, root.cachePath]
    }

    // Seed the history with the clipboard content at startup.
    Process {
        id: seeder
        running: true
        command: ["sh", "-c", "wl-paste -n 2>/dev/null | python3 " + root.shellQuote(root.scriptPath) + " " + root.shellQuote(root.cachePath)]
    }

    Process {
        id: clearProc
        command: ["sh", "-c", "mkdir -p ~/.cache/quickshell && printf '[]' > " + root.shellQuote(root.cachePath)]
        onExited: {
            root.entries = []
            root.loadHistory()
        }
    }

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    FileView {
        id: clipFile
        path: root.cachePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const raw = text().trim()
                const parsed = raw.length > 0 ? JSON.parse(raw) : []
                root.entries = Array.isArray(parsed) ? parsed : []
            } catch (e) {
                // Keep the last good list if the file is mid-write.
            }
        }
    }

    PopupWindow {
        id: popup
        visible: root.open
        anchor.item: root
        anchor.rect.y: root.height + 6
        anchor.rect.x: Math.round((root.width - implicitWidth) / 2)
        anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
        implicitWidth: 340
        implicitHeight: 44 + (root.entries.length === 0 ? 48 : Math.min(root.entries.length, 9) * 34) + 8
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
                anchors.fill: parent
                anchors.margins: 8
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "Clipboard"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: "clear"
                        color: clearMouse.containsMouse ? Theme.critical : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.clearHistory()
                        }
                    }
                }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 2
                    model: root.entries
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: entryRow
                        required property string modelData
                        readonly property bool hovered: entryMouse.containsMouse

                        width: list.width
                        height: 32
                        radius: Theme.radius
                        color: hovered ? Theme.bgHover : "transparent"
                        border.color: hovered ? Theme.accentFoam : "transparent"
                        border.width: hovered ? 1 : 0

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 6
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            text: String(entryRow.modelData).replace(/\s+/g, " ")
                            color: entryRow.hovered ? Theme.accentFoam : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        MouseArea {
                            id: entryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.copyEntry(entryRow.modelData)
                        }
                    }
                }

                Text {
                    visible: root.entries.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "Clipboard history is empty."
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }
        }
    }
}
