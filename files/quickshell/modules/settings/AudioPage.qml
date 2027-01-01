import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property bool available: true
    property var sinks: []
    property var sources: []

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
        return Number.isFinite(v) ? Math.max(0, Math.min(1.5, v)) : 0
    }
    readonly property real sourceVolume: {
        if (!sourceAudio) return 0
        const v = Number(sourceAudio.volume)
        return Number.isFinite(v) ? Math.max(0, Math.min(1.5, v)) : 0
    }
    readonly property int pct: Math.round(volume * 100)
    readonly property int sourcePct: Math.round(sourceVolume * 100)

    function setVolume(v) {
        if (!audio) return
        audio.volume = Math.max(0, Math.min(1.5, v))
    }

    function toggleMute() {
        if (audio) audio.muted = !audio.muted
    }

    function setSourceVolume(v) {
        if (!sourceAudio) return
        sourceAudio.volume = Math.max(0, Math.min(1.5, v))
    }

    function toggleSourceMute() {
        if (sourceAudio) sourceAudio.muted = !sourceAudio.muted
    }

    function refresh() {
        if (sinkPoll.running) return
        sinkPoll.running = true
    }

    function setDefaultDevice(id) {
        defaultProc.command = ["wpctl", "set-default", String(id)]
        defaultProc.running = true
    }

    onVisibleChanged: if (visible) refresh()

    Process {
        id: sinkPoll
        command: ["sh", "-c", "if ! command -v wpctl >/dev/null 2>&1; then echo MISSING; exit 0; fi; wpctl status 2>/dev/null | awk '/^Audio/{a=1} /^Video/{a=0} a && /Sinks:/{sec=\"SINK\"; next} a && /Sources:/{sec=\"SRC\"; next} a && /(Devices:|Filters:|Streams:|Clients:)/{sec=\"\"; next} a && sec!=\"\" {print sec \":\" $0}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.available = text.indexOf("MISSING") === -1
                const lines = text.split("\n")
                const sinkList = []
                const sourceList = []
                for (let i = 0; i < lines.length; i++) {
                    const raw = lines[i]
                    const match = raw.match(/^(SINK|SRC):(.*)$/)
                    if (!match) continue
                    const clean = match[2].replace(/\s*\[.*$/, "").replace(/^[│|\s]+/, "")
                    const m = clean.match(/^(\*)?\s*(\d+)\.\s+(.+)$/)
                    if (!m) continue
                    const item = { id: Number(m[2]), name: m[3].trim(), isDefault: m[1] === "*" }
                    if (match[1] === "SINK") sinkList.push(item)
                    else sourceList.push(item)
                }
                root.sinks = sinkList
                root.sources = sourceList
            }
        }
    }

    Process {
        id: defaultProc
        stdout: StdioCollector { onStreamFinished: root.refresh() }
    }

    Timer {
        interval: 10000
        running: root.visible
        repeat: true
        onTriggered: root.refresh()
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
                    text: "Sound"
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
                text: "Output"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Text {
                visible: !root.sink
                text: "No audio output found."
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                visible: root.sink !== null
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    implicitWidth: 40
                    implicitHeight: 26
                    radius: Theme.radius
                    color: muteMouse.containsMouse ? Theme.bgHover : "transparent"
                    border.color: root.muted ? Theme.critical : Theme.borderOuter
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: root.muted ? "mute" : "on"
                        color: root.muted ? Theme.critical : Theme.accentFoam
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: muteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleMute()
                    }
                }

                Rectangle {
                    id: volTrack
                    Layout.fillWidth: true
                    implicitHeight: 22
                    radius: Theme.radius
                    color: Theme.bgWindow
                    border.color: Theme.borderOuter
                    border.width: 1
                    clip: true

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Math.max(0, Math.min(1, root.volume / 1.5)) * volTrack.width
                        color: root.muted ? Theme.borderOuter : Theme.accentTeal
                        radius: Theme.radius
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.muted ? "muted" : (root.pct + "%")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onPressed: function(mouse) { root.setVolume((mouse.x / volTrack.width) * 1.5) }
                        onPositionChanged: function(mouse) {
                            if (pressed) root.setVolume((mouse.x / volTrack.width) * 1.5)
                        }
                        onWheel: function(wheel) {
                            const dy = Number(wheel.angleDelta.y)
                            if (!Number.isFinite(dy) || dy === 0) return
                            root.setVolume(root.volume + (dy > 0 ? 0.05 : -0.05))
                        }
                    }
                }
            }

            Text {
                visible: root.sink !== null
                Layout.fillWidth: true
                text: root.sink ? (root.sink.description || root.sink.name || "output") : ""
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            Text {
                text: "Output devices"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Text {
                visible: !root.available
                text: "wpctl is not installed."
                color: Theme.critical
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            ColumnLayout {
                visible: root.available
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: root.sinks
                    delegate: Rectangle {
                        id: sinkRow
                        required property var modelData
                        readonly property bool hovered: sinkMouse.containsMouse

                        Layout.fillWidth: true
                        implicitHeight: 28
                        radius: Theme.radius
                        color: hovered ? Theme.bgHover : "transparent"
                        border.color: hovered ? Theme.accentFoam : "transparent"
                        border.width: hovered ? 1 : 0

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.right: sinkState.left
                            anchors.rightMargin: 8
                            text: sinkRow.modelData.name
                            elide: Text.ElideRight
                            color: sinkRow.modelData.isDefault ? Theme.accentFoam : (sinkRow.hovered ? Theme.accentFoam : Theme.textPrimary)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: sinkRow.modelData.isDefault ? Font.DemiBold : Font.Normal
                        }

                        Text {
                            id: sinkState
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            text: sinkRow.modelData.isDefault ? "default" : "use"
                            color: sinkRow.modelData.isDefault ? Theme.accentFoam : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: sinkMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!sinkRow.modelData.isDefault)
                                    root.setDefaultDevice(sinkRow.modelData.id)
                            }
                        }
                    }
                }

                Text {
                    visible: root.available && root.sinks.length === 0
                    text: "no output devices found"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.leftMargin: 8
                    Layout.topMargin: 4
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                text: "Input"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Text {
                visible: !root.source
                text: "No audio input found."
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                visible: root.source !== null
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    implicitWidth: 40
                    implicitHeight: 26
                    radius: Theme.radius
                    color: micMuteMouse.containsMouse ? Theme.bgHover : "transparent"
                    border.color: root.sourceMuted ? Theme.critical : Theme.borderOuter
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: root.sourceMuted ? "mute" : "on"
                        color: root.sourceMuted ? Theme.critical : Theme.accentFoam
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: micMuteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleSourceMute()
                    }
                }

                Rectangle {
                    id: micTrack
                    Layout.fillWidth: true
                    implicitHeight: 22
                    radius: Theme.radius
                    color: Theme.bgWindow
                    border.color: Theme.borderOuter
                    border.width: 1
                    clip: true

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Math.max(0, Math.min(1, root.sourceVolume / 1.5)) * micTrack.width
                        color: root.sourceMuted ? Theme.borderOuter : Theme.accentCyan
                        radius: Theme.radius
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.sourceMuted ? "muted" : (root.sourcePct + "%")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onPressed: function(mouse) { root.setSourceVolume((mouse.x / micTrack.width) * 1.5) }
                        onPositionChanged: function(mouse) {
                            if (pressed) root.setSourceVolume((mouse.x / micTrack.width) * 1.5)
                        }
                        onWheel: function(wheel) {
                            const dy = Number(wheel.angleDelta.y)
                            if (!Number.isFinite(dy) || dy === 0) return
                            root.setSourceVolume(root.sourceVolume + (dy > 0 ? 0.05 : -0.05))
                        }
                    }
                }
            }

            Text {
                visible: root.source !== null
                Layout.fillWidth: true
                text: root.source ? (root.source.description || root.source.name || "input") : ""
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            Text {
                text: "Input devices"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            ColumnLayout {
                visible: root.available
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: root.sources
                    delegate: Rectangle {
                        id: sourceRow
                        required property var modelData
                        readonly property bool hovered: sourceMouse.containsMouse

                        Layout.fillWidth: true
                        implicitHeight: 28
                        radius: Theme.radius
                        color: hovered ? Theme.bgHover : "transparent"
                        border.color: hovered ? Theme.accentFoam : "transparent"
                        border.width: hovered ? 1 : 0

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.right: sourceState.left
                            anchors.rightMargin: 8
                            text: sourceRow.modelData.name
                            elide: Text.ElideRight
                            color: sourceRow.modelData.isDefault ? Theme.accentFoam : (sourceRow.hovered ? Theme.accentFoam : Theme.textPrimary)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: sourceRow.modelData.isDefault ? Font.DemiBold : Font.Normal
                        }

                        Text {
                            id: sourceState
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            text: sourceRow.modelData.isDefault ? "default" : "use"
                            color: sourceRow.modelData.isDefault ? Theme.accentFoam : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: sourceMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!sourceRow.modelData.isDefault)
                                    root.setDefaultDevice(sourceRow.modelData.id)
                            }
                        }
                    }
                }

                Text {
                    visible: root.available && root.sources.length === 0
                    text: "no input devices found"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.leftMargin: 8
                    Layout.topMargin: 4
                }
            }

            Item { Layout.preferredHeight: 4 }
        }
    }
}
