import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import "../components"

PopupWindow {
    id: popup

    required property Item anchorItem
    property var player: null
    property bool open: false
    signal closeRequested()

    property real curPos: 0
    property real curLen: 0

    function toTime(seconds) {
        const s = Math.max(0, Math.floor(Number(seconds) || 0))
        const m = Math.floor(s / 60)
        const sec = s % 60
        return m + ":" + (sec < 10 ? "0" : "") + sec
    }

    function updatePosition() {
        if (!popup.player) {
            popup.curPos = 0
            popup.curLen = 0
            return
        }
        const p = Number(popup.player.position)
        const l = Number(popup.player.length)
        popup.curPos = Number.isFinite(p) && p >= 0 ? p : 0
        popup.curLen = Number.isFinite(l) && l > 0 ? l : 0
    }

    function seekTo(fraction) {
        if (!popup.player || !popup.player.canSeek || popup.curLen <= 0) return
        const f = Math.max(0, Math.min(1, fraction))
        const target = f * popup.curLen
        popup.player.seek(target - popup.curPos)
        popup.curPos = target
    }

    function cycleLoop() {
        if (!popup.player || !popup.player.loopSupported) return
        const cur = popup.player.loopState
        if (cur === MprisLoopState.None) popup.player.loopState = MprisLoopState.Track
        else if (cur === MprisLoopState.Track) popup.player.loopState = MprisLoopState.Playlist
        else popup.player.loopState = MprisLoopState.None
    }

    function loopLabel() {
        if (!popup.player) return "loop"
        const cur = popup.player.loopState
        if (cur === MprisLoopState.Track) return "loop 1"
        if (cur === MprisLoopState.Playlist) return "loop all"
        return "loop off"
    }

    visible: open
    onVisibleChanged: if (visible) updatePosition()
    onPlayerChanged: updatePosition()

    anchor.item: anchorItem
    anchor.rect.y: anchorItem ? anchorItem.height + 6 : 0
    anchor.rect.x: anchorItem ? Math.round((anchorItem.width - implicitWidth) / 2) : 0
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip

    implicitWidth: 330
    implicitHeight: content.implicitHeight + 20
    color: "transparent"

    HyprlandFocusGrab {
        windows: popup.anchorItem && popup.anchorItem.QsWindow.window
            ? [popup, popup.anchorItem.QsWindow.window]
            : [popup]
        active: popup.visible
        onCleared: popup.closeRequested()
    }

    Timer {
        interval: 500
        running: popup.visible
        repeat: true
        onTriggered: popup.updatePosition()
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
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    implicitWidth: 56
                    implicitHeight: 56
                    radius: Theme.radius
                    color: Theme.bgWindow
                    border.color: Theme.borderSubtle
                    border.width: 1
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: 1
                        source: popup.player && popup.player.trackArtUrl ? popup.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !popup.player || !popup.player.trackArtUrl
                        text: "♪"
                        color: Theme.textMuted
                        font.pixelSize: 24
                        font.family: Theme.fontFamily
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: popup.player ? (popup.player.trackTitle || "Unknown title") : "No player"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    Text {
                        Layout.fillWidth: true
                        text: popup.player ? (popup.player.trackArtist || "Unknown artist") : ""
                        color: Theme.textSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    Text {
                        Layout.fillWidth: true
                        text: popup.player ? (popup.player.trackAlbum || "") : ""
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }
            }

            // Progress bar
            Rectangle {
                id: progressBar
                Layout.fillWidth: true
                implicitHeight: 8
                radius: Math.min(Theme.radius, 4)
                color: Theme.bgWindow
                border.color: Theme.borderSubtle
                border.width: 1
                clip: true

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: progressBar.width * (popup.curLen > 0 ? Math.max(0, Math.min(1, popup.curPos / popup.curLen)) : 0)
                    color: Theme.accentFoam
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        popup.seekTo(mouse.x / progressBar.width)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: popup.toTime(popup.curPos)
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: popup.toTime(popup.curLen)
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    implicitWidth: 46
                    implicitHeight: 26
                    radius: Theme.radius
                    color: shuffleMouse.containsMouse ? Theme.bgHover : "transparent"
                    border.color: popup.player && popup.player.shuffle ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1
                    visible: popup.player && popup.player.shuffleSupported

                    Text {
                        anchors.centerIn: parent
                        text: "shuffle"
                        color: popup.player && popup.player.shuffle ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                    }
                    MouseArea {
                        id: shuffleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (popup.player) popup.player.shuffle = !popup.player.shuffle
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 28
                    radius: Theme.radius
                    color: prevMouse.containsMouse ? Theme.bgHover : "transparent"
                    border.color: prevMouse.containsMouse ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "⏮"
                        color: prevMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                        font.pixelSize: 13
                    }
                    MouseArea {
                        id: prevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (popup.player) popup.player.previous()
                    }
                }

                Rectangle {
                    implicitWidth: 42
                    implicitHeight: 28
                    radius: Theme.radius
                    color: playMouse.containsMouse ? Theme.bgHover : Theme.accentTeal
                    border.color: Theme.accentFoam
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: popup.player && popup.player.isPlaying ? "⏸" : "▶"
                        color: Theme.textPrimary
                        font.pixelSize: 13
                    }
                    MouseArea {
                        id: playMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (popup.player) popup.player.togglePlaying()
                    }
                }

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 28
                    radius: Theme.radius
                    color: nextMouse.containsMouse ? Theme.bgHover : "transparent"
                    border.color: nextMouse.containsMouse ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "⏭"
                        color: nextMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                        font.pixelSize: 13
                    }
                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (popup.player) popup.player.next()
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: loopText.implicitWidth + 14
                    implicitHeight: 26
                    radius: Theme.radius
                    color: loopMouse.containsMouse ? Theme.bgHover : "transparent"
                    border.color: popup.player && popup.player.loopState !== MprisLoopState.None ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1
                    visible: popup.player && popup.player.loopSupported

                    Text {
                        id: loopText
                        anchors.centerIn: parent
                        text: popup.loopLabel()
                        color: popup.player && popup.player.loopState !== MprisLoopState.None ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                    }
                    MouseArea {
                        id: loopMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.cycleLoop()
                    }
                }
            }
        }
    }
}
