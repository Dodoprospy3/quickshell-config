import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import "../components"

PopupWindow {
    id: popup

    required property Item anchorItem
    property bool open: false
    signal closeRequested()

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var audio: sink ? sink.audio : null
    readonly property var sourceAudio: source ? source.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property bool sourceMuted: sourceAudio ? sourceAudio.muted : false
    readonly property real volume: {
        if (!audio) return 0
        const v = Number(audio.volume)
        return Number.isFinite(v) ? Math.max(0, Math.min(1, v)) : 0
    }
    readonly property real sourceVolume: {
        if (!sourceAudio) return 0
        const v = Number(sourceAudio.volume)
        return Number.isFinite(v) ? Math.max(0, Math.min(1, v)) : 0
    }

    function setVolume(v) {
        if (audio) audio.volume = Math.max(0, Math.min(1, v))
    }

    function setSourceVolume(v) {
        if (sourceAudio) sourceAudio.volume = Math.max(0, Math.min(1, v))
    }

    visible: open

    anchor.item: anchorItem
    anchor.rect.y: anchorItem ? anchorItem.height + 6 : 0
    anchor.rect.x: anchorItem ? Math.round((anchorItem.width - implicitWidth) / 2) : 0
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip

    implicitWidth: 280
    implicitHeight: content.implicitHeight + 20
    color: "transparent"

    HyprlandFocusGrab {
        windows: popup.anchorItem && popup.anchorItem.QsWindow.window
            ? [popup, popup.anchorItem.QsWindow.window]
            : [popup]
        active: popup.visible
        onCleared: popup.closeRequested()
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

            Text {
                text: "Sound"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Output"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 48
                }
                VolumeSlider {
                    Layout.fillWidth: true
                    value: popup.volume
                    fillColor: popup.muted ? Theme.textMuted : Theme.accentFoam
                    onSetValue: function(v) { popup.setVolume(v) }
                }
                Text {
                    text: popup.muted ? "mute" : (Math.round(popup.volume * 100) + "%")
                    color: popup.muted ? Theme.critical : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 24
                radius: Theme.radius
                color: outMuteMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: outMuteMouse.containsMouse ? Theme.accentFoam : Theme.borderOuter
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: popup.muted ? "unmute output" : "mute output"
                    color: outMuteMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                MouseArea {
                    id: outMuteMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (popup.audio) popup.audio.muted = !popup.audio.muted
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Input"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 48
                }
                VolumeSlider {
                    Layout.fillWidth: true
                    value: popup.sourceVolume
                    fillColor: popup.sourceMuted ? Theme.textMuted : Theme.accentGlow
                    onSetValue: function(v) { popup.setSourceVolume(v) }
                }
                Text {
                    text: popup.sourceMuted ? "mute" : (Math.round(popup.sourceVolume * 100) + "%")
                    color: popup.sourceMuted ? Theme.critical : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 24
                radius: Theme.radius
                color: inMuteMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: inMuteMouse.containsMouse ? Theme.accentFoam : Theme.borderOuter
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: popup.sourceMuted ? "unmute input" : "mute input"
                    color: inMuteMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                MouseArea {
                    id: inMuteMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (popup.sourceAudio) popup.sourceAudio.muted = !popup.sourceAudio.muted
                }
            }
        }
    }
}
