import Quickshell.Services.Mpris
import QtQuick
import "../components"

Item {
    id: root
    property var shellState: null
    property bool inFloatingPanel: false
    property bool localPopupOpen: false

    readonly property bool popupOpen: shellState ? shellState.activePopup === "media" : localPopupOpen

    readonly property var activePlayer: {
        const list = Mpris.players && Mpris.players.values ? Mpris.players.values : []
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].isPlaying)
                return list[i]
        }
        return list.length > 0 ? list[0] : null
    }

    readonly property int maxTextWidth: inFloatingPanel ? 180 : 170
    visible: inFloatingPanel || activePlayer !== null
    implicitWidth: Math.min(mediaText.implicitWidth, maxTextWidth)
    implicitHeight: mediaText.implicitHeight

    readonly property string labelText: {
        if (!activePlayer) return "♪ idle"
        const icon = activePlayer.isPlaying ? "▸" : "⏸"
        const title = activePlayer.trackTitle || "Unknown"
        const artist = activePlayer.trackArtist || ""
        return icon + " " + (artist ? artist + " - " + title : title)
    }

    function togglePopup() {
        if (shellState) shellState.togglePopup("media")
        else localPopupOpen = !localPopupOpen
    }

    function closePopup() {
        if (shellState) shellState.closePopups("media")
        else localPopupOpen = false
    }

    Text {
        id: mediaText
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.maxTextWidth)
        text: root.labelText
        color: root.activePlayer && root.activePlayer.isPlaying ? Theme.accentFoam : Theme.textMuted
        font.pixelSize: 11
        font.family: Theme.fontFamily
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        maximumLineCount: 1
    }

    function activate(mouse) {
        if (!root.activePlayer && !root.inFloatingPanel) return
        const button = mouse && mouse.button !== undefined ? mouse.button : Qt.LeftButton
        if (root.inFloatingPanel) {
            if (!root.activePlayer) return
            if (button === Qt.LeftButton) root.activePlayer.togglePlaying()
            else if (button === Qt.RightButton) root.activePlayer.next()
            else if (button === Qt.MiddleButton) root.activePlayer.previous()
            return
        }
        if (button === Qt.LeftButton) root.togglePopup()
        else if (button === Qt.RightButton) root.activePlayer.next()
        else if (button === Qt.MiddleButton) root.activePlayer.previous()
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.inFloatingPanel
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
    }

    MediaPopup {
        anchorItem: root
        player: root.activePlayer
        open: root.popupOpen && !root.inFloatingPanel && root.visible
        onCloseRequested: root.closePopup()
    }
}
