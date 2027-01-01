import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property string hostname: ""
    property string kernel: ""
    property string uptime: ""
    property string osName: ""
    property string loadAvg: ""
    property string memUsed: ""
    property string battery: ""
    property string monitors: ""
    property int cpuPct: -1
    property real prevCpuTotal: 0
    property real prevCpuIdle: 0
    property string disk: ""
    property string temp: ""
    property string pendingAction: ""

    readonly property var powerActions: [
        { label: "lock", cmd: ["hyprlock"], confirm: false },
        { label: "logout", cmd: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()' 2>/dev/null || loginctl terminate-user \"$USER\""], confirm: false },
        { label: "reboot", cmd: ["systemctl", "reboot"], confirm: true },
        { label: "shutdown", cmd: ["systemctl", "poweroff"], confirm: true }
    ]

    function refresh() {
        if (pollProc.running) return
        pollProc.running = true
    }

    function runAction(action) {
        if (action.confirm && pendingAction !== action.label) {
            pendingAction = action.label
            confirmTimer.restart()
            return
        }
        pendingAction = ""
        Quickshell.execDetached(action.cmd)
    }

    onVisibleChanged: if (visible) refresh()

    Timer {
        id: confirmTimer
        interval: 4000
        onTriggered: root.pendingAction = ""
    }

    Timer {
        interval: 5000
        running: root.visible
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        id: cpuKick
        interval: 600
        onTriggered: root.refresh()
    }

    Process {
        id: pollProc
        command: ["sh", "-c", "echo \"HOST:$(hostname 2>/dev/null)\"; echo \"KERNEL:$(uname -r 2>/dev/null)\"; echo \"UPTIME:$(uptime -p 2>/dev/null | sed 's/^up //')\"; echo \"OS:$(grep PRETTY_NAME /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '\\\"')\"; echo \"LOAD:$(cut -d' ' -f1-3 /proc/loadavg 2>/dev/null)\"; echo \"MEM:$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{if(t>0) printf \"%d%%\", (t-a)*100/t}' /proc/meminfo 2>/dev/null)\"; echo \"CPU:$(head -n1 /proc/stat 2>/dev/null)\"; echo \"DISK:$(df -h / 2>/dev/null | awk 'NR==2{print $3, $2, $5}')\"; echo \"TEMP:$(for h in /sys/class/hwmon/hwmon*; do n=$(cat \"$h/name\" 2>/dev/null); t=$(cat \"$h/temp1_input\" 2>/dev/null); [ -n \"$t\" ] && echo \"$n $((t/1000))\"; done | sort -k2 -n | tail -n1)\"; if [ -r /sys/class/power_supply/BAT1/capacity ]; then echo \"BAT:$(cat /sys/class/power_supply/BAT1/capacity)% $(cat /sys/class/power_supply/BAT1/status 2>/dev/null)\"; fi; if command -v hyprctl >/dev/null 2>&1; then hyprctl monitors 2>/dev/null | awk '/^Monitor/{name=$2; getline; print \"MON:\" name \" \" $1}'; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                const mons = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    if (line.indexOf("HOST:") === 0) root.hostname = line.slice(5)
                    else if (line.indexOf("KERNEL:") === 0) root.kernel = line.slice(7)
                    else if (line.indexOf("UPTIME:") === 0) root.uptime = line.slice(7)
                    else if (line.indexOf("OS:") === 0) root.osName = line.slice(3)
                    else if (line.indexOf("LOAD:") === 0) root.loadAvg = line.slice(5)
                    else if (line.indexOf("MEM:") === 0) root.memUsed = line.slice(4)
                    else if (line.indexOf("BAT:") === 0) root.battery = line.slice(4)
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
                            if (root.prevCpuTotal > 0 && total > root.prevCpuTotal) {
                                const dt = total - root.prevCpuTotal
                                const di = idle - root.prevCpuIdle
                                root.cpuPct = Math.max(0, Math.min(100, Math.round((1 - di / dt) * 100)))
                            } else if (root.prevCpuTotal <= 0) {
                                cpuKick.restart()
                            }
                            root.prevCpuTotal = total
                            root.prevCpuIdle = idle
                        }
                    }
                    else if (line.indexOf("DISK:") === 0) {
                        const parts = line.slice(5).trim().split(/\s+/)
                        root.disk = parts.length >= 3 ? (parts[0] + " used / " + parts[1] + " (" + parts[2] + ")") : line.slice(5).trim()
                    }
                    else if (line.indexOf("TEMP:") === 0) {
                        const t = line.slice(5).trim()
                        if (t.length > 0) {
                            const parts = t.split(/\s+/)
                            const deg = parts.pop()
                            root.temp = deg + "°C" + (parts.length > 0 ? " (" + parts.join(" ") + ")" : "")
                        } else {
                            root.temp = ""
                        }
                    }
                    else if (line.indexOf("MON:") === 0) mons.push(line.slice(4))
                }
                root.monitors = mons.join("\n")
            }
        }
    }

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentCol.implicitHeight
        clip: true

        ColumnLayout {
            id: contentCol
            width: parent.width
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "System"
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

            Repeater {
                model: [
                    { label: "Host", value: root.hostname },
                    { label: "System", value: root.osName },
                    { label: "Kernel", value: root.kernel },
                    { label: "Uptime", value: root.uptime },
                    { label: "Memory", value: root.memUsed },
                    { label: "CPU", value: root.cpuPct >= 0 ? root.cpuPct + "%" : "" },
                    { label: "Disk", value: root.disk },
                    { label: "Temp", value: root.temp },
                    { label: "Load", value: root.loadAvg }
                ]
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 8
                    visible: modelData.value.length > 0
                    Text {
                        Layout.preferredWidth: 64
                        text: modelData.label
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.value
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
            }

            RowLayout {
                visible: root.battery.length > 0
                Layout.fillWidth: true
                spacing: 8
                Text {
                    Layout.preferredWidth: 64
                    text: "Battery"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
                Text {
                    Layout.fillWidth: true
                    text: root.battery
                    color: Theme.accentFoam
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }

            Rectangle {
                visible: root.monitors.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                visible: root.monitors.length > 0
                text: "Displays"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Text {
                visible: root.monitors.length > 0
                Layout.fillWidth: true
                text: root.monitors
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 12
                lineHeight: 1.3
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                text: "Power"
                color: Theme.textSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.powerActions
                    delegate: Rectangle {
                        id: actionBtn
                        required property var modelData
                        readonly property bool confirmState: root.pendingAction === modelData.label
                        readonly property bool hovered: btnMouse.containsMouse

                        implicitWidth: btnLabel.implicitWidth + 18
                        implicitHeight: 26
                        radius: Theme.radius
                        color: confirmState ? Theme.bgHover : (hovered ? Theme.bgHover : "transparent")
                        border.color: confirmState ? Theme.critical : (hovered ? Theme.accentFoam : Theme.borderOuter)
                        border.width: 1

                        Text {
                            id: btnLabel
                            anchors.centerIn: parent
                            text: actionBtn.confirmState ? ("sure? " + actionBtn.modelData.label) : actionBtn.modelData.label
                            color: actionBtn.confirmState ? Theme.critical : (actionBtn.hovered ? Theme.accentFoam : Theme.textPrimary)
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: btnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.runAction(actionBtn.modelData)
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Item { Layout.preferredHeight: 4 }
        }
    }
}
