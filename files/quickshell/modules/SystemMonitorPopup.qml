import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

PopupWindow {
    id: popup

    required property Item anchorItem
    property bool open: false
    signal closeRequested()

    property int cpuPct: 0
    property real prevCpuTotal: 0
    property real prevCpuIdle: 0
    property int cores: 0
    property int memPct: 0
    property string memText: "--"
    property string swapText: "--"
    property string loadAvg: "--"
    property string uptime: "--"
    property string temp: "--"
    property string disk: "--"
    property int netRx: 0
    property int netTx: 0
    property real prevRx: 0
    property real prevTx: 0
    property double prevNetAt: 0
    property string downRate: "0 KB/s"
    property string upRate: "0 KB/s"
    property var procs: []
    property bool refreshing: false

    function refresh() {
        if (poll.running) return
        refreshing = true
        poll.running = true
    }

    function fmtBytes(n) {
        if (!Number.isFinite(n) || n < 0) return "0 B"
        if (n < 1024) return Math.round(n) + " B"
        if (n < 1024 * 1024) return (n / 1024).toFixed(1) + " KB"
        if (n < 1024 * 1024 * 1024) return (n / 1024 / 1024).toFixed(1) + " MB"
        return (n / 1024 / 1024 / 1024).toFixed(2) + " GB"
    }

    function fmtUptime(sec) {
        const s = Math.max(0, Math.floor(Number(sec) || 0))
        const d = Math.floor(s / 86400)
        const h = Math.floor((s % 86400) / 3600)
        const m = Math.floor((s % 3600) / 60)
        if (d > 0) return d + "d " + h + "h " + m + "m"
        if (h > 0) return h + "h " + m + "m"
        return m + "m"
    }

    visible: open
    onVisibleChanged: {
        if (visible) {
            prevNetAt = Date.now()
            refresh()
        }
    }

    anchor.item: anchorItem
    anchor.rect.y: anchorItem ? anchorItem.height + 6 : 0
    anchor.rect.x: anchorItem ? Math.round((anchorItem.width - implicitWidth) / 2) : 0
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip

    implicitWidth: 360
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
        interval: 1500
        running: popup.visible
        repeat: true
        onTriggered: popup.refresh()
    }

    Process {
        id: poll
        command: ["sh", "-c", "echo \"CORES:$(grep -c '^cpu[0-9]' /proc/stat)\"; echo \"CPU:$(grep '^cpu ' /proc/stat)\"; echo \"MEM:$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} /SwapTotal/{st=$2} /SwapFree/{sf=$2} END{print t\" \"a\" \"st\" \"sf}' /proc/meminfo)\"; echo \"LOAD:$(cut -d' ' -f1-3 /proc/loadavg)\"; echo \"UP:$(cut -d' ' -f1 /proc/uptime)\"; echo \"TEMP:$(for h in /sys/class/hwmon/hwmon*; do n=$(cat \\\"$h/name\\\" 2>/dev/null); t=$(cat \\\"$h/temp1_input\\\" 2>/dev/null); [ -n \\\"$t\\\" ] && echo \\\"$n $((t/1000))\\\"; done | sort -k2 -n | tail -n1)\"; echo \"DISK:$(df -h / 2>/dev/null | awk 'NR==2{print $3, $2, $5}')\"; echo \"NET:$(awk '/^ *[a-z0-9]+:/{if($1!=\\\"lo:\\\"){split($0,a,\\\":\\\"); n=split(a[2],b,\\\" \\\"); rx+=b[1]; tx+=b[9]}} END{printf \\\"%d %d\\\", rx, tx}' /proc/net/dev)\"; echo \"PROCS:\"; ps -eo pcpu,pmem,comm --sort=-pcpu 2>/dev/null | sed -n '2,7p'"]
        stdout: StdioCollector {
            onStreamFinished: {
                popup.refreshing = false
                const lines = text.split("\n")
                let inProcs = false
                const procs = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    if (line === "PROCS:") {
                        inProcs = true
                        continue
                    }
                    if (inProcs) {
                        const parts = line.split(/\s+/)
                        if (parts.length >= 3) {
                            const name = parts.slice(2).join(" ")
                            procs.push({
                                cpu: Number(parts[0]) || 0,
                                mem: Number(parts[1]) || 0,
                                name: name.length > 16 ? name.slice(0, 15) + "…" : name
                            })
                        }
                        continue
                    }
                    if (line.indexOf("CORES:") === 0) popup.cores = parseInt(line.slice(6), 10) || 0
                    else if (line.indexOf("CPU:") === 0) {
                        const m = line.slice(4).trim().split(/\s+/)
                        if (m.length >= 5 && m[0] === "cpu") {
                            let total = 0
                            let idle = 0
                            for (let j = 1; j < m.length; j++) {
                                const v = Number(m[j]) || 0
                                total += v
                                if (j === 4 || j === 5) idle += v
                            }
                            if (popup.prevCpuTotal > 0 && total > popup.prevCpuTotal) {
                                const dt = total - popup.prevCpuTotal
                                const di = idle - popup.prevCpuIdle
                                popup.cpuPct = Math.max(0, Math.min(100, Math.round((1 - di / dt) * 100)))
                            }
                            popup.prevCpuTotal = total
                            popup.prevCpuIdle = idle
                        }
                    } else if (line.indexOf("MEM:") === 0) {
                        const p = line.slice(4).trim().split(/\s+/).map(Number)
                        const total = p[0] || 0
                        const avail = p[1] || 0
                        const st = p[2] || 0
                        const sf = p[3] || 0
                        const used = Math.max(0, total - avail)
                        popup.memPct = total > 0 ? Math.max(0, Math.min(100, Math.round(used * 100 / total))) : 0
                        popup.memText = popup.fmtBytes(used * 1024) + " / " + popup.fmtBytes(total * 1024)
                        popup.swapText = st > 0 ? popup.fmtBytes((st - sf) * 1024) + " / " + popup.fmtBytes(st * 1024) : "none"
                    } else if (line.indexOf("LOAD:") === 0) popup.loadAvg = line.slice(5).trim()
                    else if (line.indexOf("UP:") === 0) popup.uptime = popup.fmtUptime(parseFloat(line.slice(3)))
                    else if (line.indexOf("TEMP:") === 0) {
                        const t = line.slice(5).trim()
                        if (t.length > 0) {
                            const parts = t.split(/\s+/)
                            const deg = parts.pop()
                            popup.temp = deg + "°C" + (parts.length > 0 ? " (" + parts.join(" ") + ")" : "")
                        } else popup.temp = "--"
                    } else if (line.indexOf("DISK:") === 0) {
                        const parts = line.slice(5).trim().split(/\s+/)
                        popup.disk = parts.length >= 3 ? (parts[0] + " / " + parts[1] + " (" + parts[2] + ")") : line.slice(5).trim()
                    } else if (line.indexOf("NET:") === 0) {
                        const p = line.slice(4).trim().split(/\s+/).map(Number)
                        const rx = p[0] || 0
                        const tx = p[1] || 0
                        const now = Date.now()
                        popup.netRx = rx
                        popup.netTx = tx
                        if (popup.prevNetAt > 0 && now > popup.prevNetAt) {
                            const dt = (now - popup.prevNetAt) / 1000
                            const dr = Math.max(0, (rx - popup.prevRx) / dt)
                            const du = Math.max(0, (tx - popup.prevTx) / dt)
                            popup.downRate = popup.fmtBytes(dr) + "/s"
                            popup.upRate = popup.fmtBytes(du) + "/s"
                        }
                        popup.prevRx = rx
                        popup.prevTx = tx
                        popup.prevNetAt = now
                    }
                }
                popup.procs = procs
            }
        }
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
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: "System Monitor"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                Text {
                    text: "refresh"
                    color: refreshMouse.containsMouse ? Theme.accentFoam : Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.refresh()
                    }
                }
                Text {
                    text: "×"
                    color: closeMouse.containsMouse ? Theme.critical : Theme.textMuted
                    font.pixelSize: 13
                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.closeRequested()
                    }
                }
            }

            // CPU row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: "CPU"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 46
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 10
                    radius: Math.min(Theme.radius, 5)
                    color: Theme.bgWindow
                    border.color: Theme.borderSubtle
                    border.width: 1
                    clip: true
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * Math.max(0, Math.min(1, popup.cpuPct / 100))
                        color: popup.cpuPct >= 90 ? Theme.critical : (popup.cpuPct >= 70 ? Theme.warn : Theme.accentFoam)
                    }
                }
                Text {
                    text: popup.cpuPct + "%"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 56
                    horizontalAlignment: Text.AlignRight
                }
            }

            // Memory row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: "Mem"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 46
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 10
                    radius: Math.min(Theme.radius, 5)
                    color: Theme.bgWindow
                    border.color: Theme.borderSubtle
                    border.width: 1
                    clip: true
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * Math.max(0, Math.min(1, popup.memPct / 100))
                        color: popup.memPct >= 90 ? Theme.critical : (popup.memPct >= 75 ? Theme.warn : Theme.accentGlow)
                    }
                }
                Text {
                    text: popup.memPct + "%"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 56
                    horizontalAlignment: Text.AlignRight
                }
            }

            Text {
                Layout.fillWidth: true
                text: popup.memText + "   swap " + popup.swapText
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 4
                columnSpacing: 10
                rowSpacing: 4

                Repeater {
                    model: [
                        { label: "Cores", value: String(popup.cores) },
                        { label: "Load", value: popup.loadAvg },
                        { label: "Uptime", value: popup.uptime },
                        { label: "Temp", value: popup.temp },
                        { label: "Disk", value: popup.disk },
                        { label: "Down", value: popup.downRate },
                        { label: "Up", value: popup.upRate }
                    ]
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: modelData.label
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.value
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                text: "Top processes"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: popup.procs
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.preferredWidth: 52
                            text: modelData.cpu.toFixed(1) + "%"
                            color: modelData.cpu >= 50 ? Theme.warn : Theme.accentFoam
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            horizontalAlignment: Text.AlignRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.preferredWidth: 44
                            text: modelData.mem.toFixed(1) + "%"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }
        }
    }
}
