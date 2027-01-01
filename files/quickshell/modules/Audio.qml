import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property var shellState: null
    property bool inFloatingPanel: false
    property bool localPopupOpen: false

    readonly property bool popupOpen: shellState ? shellState.activePopup === "audio" : localPopupOpen

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function togglePopup() {
        if (shellState) shellState.togglePopup("audio")
        else localPopupOpen = !localPopupOpen
    }

    function closePopup() {
        if (shellState) shellState.closePopups("audio")
        else localPopupOpen = false
    }

    function handleWheel(wheel) {
        if (!root.audio || !wheel || !wheel.angleDelta) return
        const dy = Number(wheel.angleDelta.y)
        if (!Number.isFinite(dy) || dy === 0) return
        const current = Number(root.audio.volume)
        if (!Number.isFinite(current)) return
        const step = dy > 0 ? 0.05 : -0.05
        root.audio.volume = Math.max(0.0, Math.min(1.0, current + step))
    }

    function activate(mouse) {
        if (!root.audio) return
        const button = mouse && mouse.button !== undefined ? mouse.button : Qt.LeftButton
        if (root.inFloatingPanel) {
            if (button === Qt.LeftButton) root.audio.muted = !root.audio.muted
            return
        }
        if (button === Qt.LeftButton) root.togglePopup()
        else if (button === Qt.RightButton) root.audio.muted = !root.audio.muted
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property real volume: {
        if (!audio) return 0
        const v = Number(audio.volume)
        return Number.isFinite(v) ? Math.max(0, Math.min(1.5, v)) : 0
    }
    readonly property int pct: Math.round(volume * 100)

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: "vol"
            color: Theme.textMuted
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: root.muted ? "mute" : (root.pct + "%")
            color: root.muted ? Theme.critical : (root.pct > 100 ? Theme.warn : Theme.textPrimary)
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.inFloatingPanel
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
        onWheel: function(wheel) { root.handleWheel(wheel) }
    }

    AudioPopup {
        anchorItem: root
        open: root.popupOpen && !root.inFloatingPanel
        onCloseRequested: root.closePopup()
    }
}
