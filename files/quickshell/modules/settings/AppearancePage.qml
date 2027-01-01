import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    readonly property var accentPresets: [
        { name: "teal",   teal: "#326e5f", cyan: "#275d73", glow: "#4fa894", foam: "#7ab8c9" },
        { name: "blue",   teal: "#2f5f9e", cyan: "#274b73", glow: "#5d8fd6", foam: "#7fb2e8" },
        { name: "purple", teal: "#6b4fa0", cyan: "#523d7a", glow: "#9a7fd1", foam: "#b39ddb" },
        { name: "green",  teal: "#3d7a4a", cyan: "#2d5f38", glow: "#5faa6e", foam: "#86c793" },
        { name: "orange", teal: "#8a5a2b", cyan: "#6e4622", glow: "#d99a5b", foam: "#e8b37a" },
        { name: "pink",   teal: "#8a3d6b", cyan: "#6b2f52", glow: "#d16a9e", foam: "#e28ab8" },
        { name: "red",    teal: "#8a3d3d", cyan: "#6b2f2f", glow: "#d16a6a", foam: "#e28a8a" }
    ]

    readonly property var barHeights: [30, 34, 38, 44]

    property bool hyprAvailable: true
    property int gaps: 0
    property int gapsIn: 0
    property int borderSize: 0
    property int hyprRounding: 0
    property bool blur: false
    property bool shadow: false
    property bool animations: false
    property real inactiveOpacity: 1.0
    property string statusText: ""

    readonly property var hyprControls: [
        { key: "gaps", label: "Gaps (outer)", value: root.gaps, step: 1, min: 0, max: 40 },
        { key: "gapsIn", label: "Gaps (inner)", value: root.gapsIn, step: 1, min: 0, max: 40 },
        { key: "border", label: "Border size", value: root.borderSize, step: 1, min: 0, max: 10 },
        { key: "rounding", label: "Window rounding", value: root.hyprRounding, step: 1, min: 0, max: 24 }
    ]

    function isCurrentAccent(preset) {
        return String(Theme.accentFoam).toLowerCase() === preset.foam.toLowerCase()
    }

    function applyAccent(preset) {
        Theme.applyAccent(preset)
        applyBorder(preset)
    }

    function applyPreset(id) {
        Theme.applyPreset(id)
        if (Theme.presets[id]) applyBorder(Theme.presets[id].accents)
    }

    function applyBorder(preset) {
        const teal = preset.teal
        const cyan = preset.cyan
        runHypr("hl.config({ general = { col = { active_border = { colors = {\"" + teal + "\", \"" + cyan + "\"}, angle = 45 } } } })")
    }

    function parseOption(text) {
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (!line) continue
            const idx = line.lastIndexOf(":")
            const tail = idx >= 0 ? line.slice(idx + 1) : line
            const m = tail.match(/-?\d+(\.\d+)?/)
            if (m) return Math.round(Number(m[0]))
        }
        return NaN
    }

    function parseBool(text) {
        return text.indexOf("true") !== -1
    }

    function parseFloatOption(text) {
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (!line) continue
            const idx = line.lastIndexOf(":")
            const tail = idx >= 0 ? line.slice(idx + 1) : line
            const m = tail.match(/\d+(\.\d+)?/)
            if (m) return Number(m[0])
        }
        return 1.0
    }

    function refreshHypr() {
        if (hyprPoll.running) return
        hyprPoll.running = true
    }

    function runHypr(lua) {
        if (hyprEval.running) return
        hyprEval.command = ["hyprctl", "eval", lua]
        hyprEval.running = true
    }

    function setHyprValue(key, value) {
        if (key === "gaps") Theme.gaps = value
        else if (key === "gapsIn") Theme.gapsIn = value
        else if (key === "border") Theme.borderSize = value
        else if (key === "rounding") Theme.hyprRounding = value
        Theme.save()
        if (key === "gaps") runHypr("hl.config({ general = { gaps_out = " + value + " } })")
        else if (key === "gapsIn") runHypr("hl.config({ general = { gaps_in = " + value + " } })")
        else if (key === "border") runHypr("hl.config({ general = { border_size = " + value + " } })")
        else if (key === "rounding") runHypr("hl.config({ decoration = { rounding = " + value + " } })")
    }

    function toggleBlur() {
        Theme.blur = !Theme.blur
        Theme.save()
        runHypr("hl.config({ decoration = { blur = { enabled = " + (Theme.blur ? "true" : "false") + " } } })")
    }

    function toggleShadow() {
        Theme.shadow = !Theme.shadow
        Theme.save()
        runHypr("hl.config({ decoration = { shadow = { enabled = " + (Theme.shadow ? "true" : "false") + " } } })")
    }

    function toggleAnimations() {
        Theme.animations = !Theme.animations
        Theme.save()
        runHypr("hl.config({ animations = { enabled = " + (Theme.animations ? "true" : "false") + " } })")
    }

    function toggleMode() {
        Theme.applyMode(Theme.mode === "dark" ? "light" : "dark")
    }


    function stepOpacity(delta) {
        const next = Math.max(0.3, Math.min(1.0, Math.round((inactiveOpacity + delta) * 100) / 100))
        Theme.inactiveOpacity = next
        Theme.save()
        runHypr("hl.config({ decoration = { inactive_opacity = " + next + " } })")
    }

    onVisibleChanged: if (visible) refreshHypr()

    Process {
        id: hyprEval
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                root.statusText = out.length > 0 && out !== "ok" ? out.split("\n")[out.split("\n").length - 1] : ""
                root.refreshHypr()
            }
        }
    }

    Process {
        id: hyprPoll
        command: ["sh", "-c", "if ! command -v hyprctl >/dev/null 2>&1; then echo MISSING; exit 0; fi; echo \"GAPS:\"; hyprctl getoption general:gaps_out 2>/dev/null | head -n1; echo \"GAPSIN:\"; hyprctl getoption general:gaps_in 2>/dev/null | head -n1; echo \"ANIM:\"; hyprctl getoption animations:enabled 2>/dev/null | head -n1; echo \"BORDER:\"; hyprctl getoption general:border_size 2>/dev/null | head -n1; echo \"ROUNDING:\"; hyprctl getoption decoration:rounding 2>/dev/null | head -n1; echo \"BLUR:\"; hyprctl getoption decoration:blur:enabled 2>/dev/null | head -n1; echo \"SHADOW:\"; hyprctl getoption decoration:shadow:enabled 2>/dev/null | head -n1; echo \"OPACITY:\"; hyprctl getoption decoration:inactive_opacity 2>/dev/null | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const sections = text.split(/^(GAPS:|GAPSIN:|ANIM:|BORDER:|ROUNDING:|BLUR:|SHADOW:|OPACITY:)$/m)
                root.hyprAvailable = text.indexOf("MISSING") === -1
                for (let i = 1; i + 1 < sections.length; i += 2) {
                    const key = sections[i].trim()
                    const body = sections[i + 1]
                    if (key === "GAPS:") root.gaps = root.parseOption(body)
                    else if (key === "GAPSIN:") root.gapsIn = root.parseOption(body)
                    else if (key === "ANIM:") root.animations = root.parseBool(body)
                    else if (key === "BORDER:") root.borderSize = root.parseOption(body)
                    else if (key === "ROUNDING:") root.hyprRounding = root.parseOption(body)
                    else if (key === "BLUR:") root.blur = root.parseBool(body)
                    else if (key === "SHADOW:") root.shadow = root.parseBool(body)
                    else if (key === "OPACITY:") root.inactiveOpacity = root.parseFloatOption(body)
                }
                if (root.hyprAvailable) {
                    Theme.gaps = root.gaps
                    Theme.gapsIn = root.gapsIn
                    Theme.borderSize = root.borderSize
                    Theme.hyprRounding = root.hyprRounding
                    Theme.blur = root.blur
                    Theme.shadow = root.shadow
                    Theme.animations = root.animations
                    Theme.inactiveOpacity = root.inactiveOpacity
                }
            }
        }
    }

    Timer {
        interval: 20000
        running: root.visible
        repeat: true
        onTriggered: root.refreshHypr()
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

            Text {
                text: "Appearance"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                text: "Color theme"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Flow {
                id: presetFlow
                Layout.fillWidth: true
                Layout.preferredHeight: presetFlow.implicitHeight
                spacing: 8

                Repeater {
                    model: Theme.presetOrder
                    delegate: Rectangle {
                        id: presetChip
                        required property string modelData
                        readonly property var preset: Theme.presets[presetChip.modelData]
                        readonly property bool selected: Theme.preset === presetChip.modelData
                        readonly property bool hovered: presetMouse.containsMouse

                        implicitWidth: presetRow.implicitWidth + 18
                        implicitHeight: 28
                        radius: Theme.radius
                        color: selected ? Theme.bgHover : "transparent"
                        border.color: selected ? Theme.accentFoam : (hovered ? Theme.accentFoam : Theme.borderOuter)
                        border.width: selected ? 2 : 1

                        RowLayout {
                            id: presetRow
                            anchors.centerIn: parent
                            spacing: 6

                            Repeater {
                                model: presetChip.preset ? [presetChip.preset.accents.teal, presetChip.preset.accents.glow, presetChip.preset.accents.foam] : []
                                delegate: Rectangle {
                                    required property string modelData
                                    implicitWidth: 8
                                    implicitHeight: 8
                                    radius: 4
                                    color: modelData
                                }
                            }

                            Text {
                                text: presetChip.preset ? presetChip.preset.name : presetChip.modelData
                                color: presetChip.selected ? Theme.accentFoam : Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }

                        MouseArea {
                            id: presetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.applyPreset(presetChip.modelData)
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                text: "Accent color"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.accentPresets
                    delegate: Rectangle {
                        id: swatch
                        required property var modelData
                        readonly property bool selected: root.isCurrentAccent(modelData)
                        readonly property bool hovered: swatchMouse.containsMouse

                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: Theme.radius
                        color: modelData.foam
                        border.color: selected ? Theme.textPrimary : (hovered ? Theme.accentFoam : Theme.borderOuter)
                        border.width: selected ? 2 : 1

                        Text {
                            anchors.centerIn: parent
                            visible: swatch.selected
                            text: "✓"
                            color: Theme.bgWindow
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: swatchMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.applyAccent(swatch.modelData)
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
                text: "Bar height"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.barHeights
                    delegate: Rectangle {
                        id: heightChip
                        required property int modelData
                        readonly property bool selected: Theme.barHeight === modelData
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
                            onClicked: {
                                Theme.barHeight = heightChip.modelData
                                Theme.save()
                            }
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
                text: "Corner radius"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [0, 3, 5, 8, 12]
                    delegate: Rectangle {
                        id: radiusChip
                        required property int modelData
                        readonly property bool selected: Theme.radius === modelData
                        readonly property bool hovered: radiusMouse.containsMouse

                        implicitWidth: radiusLabel.implicitWidth + 18
                        implicitHeight: 26
                        radius: Theme.radius
                        color: selected ? Theme.bgHover : "transparent"
                        border.color: selected ? Theme.accentFoam : (hovered ? Theme.accentFoam : Theme.borderOuter)
                        border.width: 1

                        Text {
                            id: radiusLabel
                            anchors.centerIn: parent
                            text: String(radiusChip.modelData)
                            color: radiusChip.selected ? Theme.accentFoam : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: radiusMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Theme.radius = radiusChip.modelData
                                Theme.save()
                            }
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

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: "Hyprland"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                Text {
                    visible: root.hyprAvailable
                    text: "refresh"
                    color: Theme.accentFoam
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refreshHypr()
                    }
                }
            }

            Text {
                visible: !root.hyprAvailable
                Layout.fillWidth: true
                text: "hyprctl is not available."
                color: Theme.critical
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Text {
                visible: root.hyprAvailable
                Layout.fillWidth: true
                text: "Changes apply now and are saved to your Hyprland config, so they survive a reboot. Accent color also sets the active window border."
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }

            ColumnLayout {
                visible: root.hyprAvailable
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: root.hyprControls
                    delegate: Rectangle {
                        id: controlRow
                        required property var modelData
                        readonly property bool hovered: rowHover.containsMouse

                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: Theme.radius
                        color: hovered ? Theme.bgHover : "transparent"
                        border.color: hovered ? Theme.accentFoam : "transparent"
                        border.width: hovered ? 1 : 0

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            text: controlRow.modelData.label
                            color: controlRow.hovered ? Theme.accentFoam : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }

                        RowLayout {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            spacing: 6

                            Rectangle {
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: Theme.radius
                                color: minusMouse.containsMouse ? Theme.bgWindow : "transparent"
                                border.color: Theme.borderOuter
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: "−"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                }

                                MouseArea {
                                    id: minusMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const v = Math.max(controlRow.modelData.min, controlRow.modelData.value - controlRow.modelData.step)
                                        root.setHyprValue(controlRow.modelData.key, v)
                                    }
                                }
                            }

                            Text {
                                text: String(controlRow.modelData.value)
                                color: Theme.accentFoam
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                horizontalAlignment: Text.AlignHCenter
                                Layout.preferredWidth: 28
                            }

                            Rectangle {
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: Theme.radius
                                color: plusMouse.containsMouse ? Theme.bgWindow : "transparent"
                                border.color: Theme.borderOuter
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: "+"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                }

                                MouseArea {
                                    id: plusMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const v = Math.min(controlRow.modelData.max, controlRow.modelData.value + controlRow.modelData.step)
                                        root.setHyprValue(controlRow.modelData.key, v)
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: rowHover
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                            z: -1
                        }
                    }
                }
            }

            Rectangle {
                visible: root.hyprAvailable
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.radius
                color: animMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: animMouse.containsMouse ? Theme.accentFoam : "transparent"
                border.width: animMouse.containsMouse ? 1 : 0

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    text: "Animations"
                    color: animMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    implicitWidth: animLabel.implicitWidth + 16
                    implicitHeight: 22
                    radius: Theme.radius
                    color: root.animations ? Theme.accentTeal : "transparent"
                    border.color: root.animations ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        id: animLabel
                        anchors.centerIn: parent
                        text: root.animations ? "on" : "off"
                        color: root.animations ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: animMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleAnimations()
                }
            }


            Rectangle {
                visible: root.hyprAvailable
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.radius
                color: modeMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: modeMouse.containsMouse ? Theme.accentFoam : "transparent"
                border.width: modeMouse.containsMouse ? 1 : 0

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    text: "Mode"
                    color: modeMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    implicitWidth: modeLabel.implicitWidth + 16
                    implicitHeight: 22
                    radius: Theme.radius
                    color: Theme.mode === "dark" ? Theme.accentTeal : Theme.accentCyan
                    border.color: Theme.mode === "dark" ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        id: modeLabel
                        anchors.centerIn: parent
                        text: Theme.mode === "dark" ? "dark" : "light"
                        color: Theme.mode === "dark" ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: modeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleMode()
                }
            }

            Rectangle {
                visible: root.hyprAvailable
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.radius
                color: blurMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: blurMouse.containsMouse ? Theme.accentFoam : "transparent"
                border.width: blurMouse.containsMouse ? 1 : 0

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    text: "Blur"
                    color: blurMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    implicitWidth: blurLabel.implicitWidth + 16
                    implicitHeight: 22
                    radius: Theme.radius
                    color: root.blur ? Theme.accentTeal : "transparent"
                    border.color: root.blur ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        id: blurLabel
                        anchors.centerIn: parent
                        text: root.blur ? "on" : "off"
                        color: root.blur ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: blurMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleBlur()
                }
            }

            Rectangle {
                visible: root.hyprAvailable
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.radius
                color: shadowMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: shadowMouse.containsMouse ? Theme.accentFoam : "transparent"
                border.width: shadowMouse.containsMouse ? 1 : 0

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    text: "Window shadow"
                    color: shadowMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    implicitWidth: shadowLabel.implicitWidth + 16
                    implicitHeight: 22
                    radius: Theme.radius
                    color: root.shadow ? Theme.accentTeal : "transparent"
                    border.color: root.shadow ? Theme.accentFoam : Theme.borderOuter
                    border.width: 1

                    Text {
                        id: shadowLabel
                        anchors.centerIn: parent
                        text: root.shadow ? "on" : "off"
                        color: root.shadow ? Theme.accentFoam : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: shadowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleShadow()
                }
            }

            Rectangle {
                visible: root.hyprAvailable
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.radius
                color: opacityHover.containsMouse ? Theme.bgHover : "transparent"
                border.color: opacityHover.containsMouse ? Theme.accentFoam : "transparent"
                border.width: opacityHover.containsMouse ? 1 : 0

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    text: "Inactive window opacity"
                    color: opacityHover.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                RowLayout {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    spacing: 6

                    Rectangle {
                        implicitWidth: 24
                        implicitHeight: 24
                        radius: Theme.radius
                        color: opMinusMouse.containsMouse ? Theme.bgWindow : "transparent"
                        border.color: Theme.borderOuter
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: "−"
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                        }
                        MouseArea {
                            id: opMinusMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.stepOpacity(-0.05)
                        }
                    }

                    Text {
                        text: Math.round(root.inactiveOpacity * 100) + "%"
                        color: Theme.accentFoam
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 36
                    }

                    Rectangle {
                        implicitWidth: 24
                        implicitHeight: 24
                        radius: Theme.radius
                        color: opPlusMouse.containsMouse ? Theme.bgWindow : "transparent"
                        border.color: Theme.borderOuter
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: "+"
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                        }
                        MouseArea {
                            id: opPlusMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.stepOpacity(0.05)
                        }
                    }
                }

                MouseArea {
                    id: opacityHover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    z: -1
                }
            }

            Text {
                visible: root.statusText.length > 0
                Layout.fillWidth: true
                text: root.statusText
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }

            Item { Layout.preferredHeight: 4 }
        }
    }
}
