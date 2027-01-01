import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property bool inFloatingPanel: false
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function activate(mouse) {
        if (!root.audio) return
        if (mouse && mouse.button !== undefined && mouse.button !== Qt.LeftButton) return
        root.audio.muted = !root.audio.muted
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
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
        onWheel: function(wheel) { root.handleWheel(wheel) }
    }
}
