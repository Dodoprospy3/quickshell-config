import Quickshell.Services.UPower
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root

    readonly property var upowerDev: UPower.displayDevice
    readonly property bool hasUPower: Boolean(upowerDev && upowerDev.ready && upowerDev.isPresent)
    property int sysPct: -1
    property string sysStatus: ""

    readonly property int upowerPct: {
        if (!hasUPower) return -1
        const p = Number(upowerDev.percentage)
        if (!Number.isFinite(p) || p < 0) return -1
        return Math.max(0, Math.min(100, Math.round(p * 100)))
    }
    readonly property int pct: hasUPower ? upowerPct : (sysPct >= 0 ? Math.max(0, Math.min(100, sysPct)) : -1)
    readonly property bool available: pct >= 0
    readonly property bool charging: hasUPower
        ? (upowerDev.state === UPowerDeviceState.Charging)
        : (sysStatus === "Charging")
    readonly property bool full: hasUPower
        ? (upowerDev.state === UPowerDeviceState.FullyCharged)
        : (sysStatus === "Full")

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: root.charging ? "chg" : (root.full ? "full" : "bat")
            color: root.charging || root.full ? Theme.accentFoam : Theme.textMuted
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: root.available ? (root.pct + "%") : "--"
            color: !root.available
                ? Theme.textMuted
                : (root.charging || root.full
                    ? Theme.accentFoam
                    : (root.pct <= 20 ? Theme.critical : (root.pct <= 40 ? Theme.warn : Theme.textPrimary)))
            font.pixelSize: 12
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            Layout.alignment: Qt.AlignVCenter
        }
    }

    Process {
        id: batteryProc
        command: ["sh", "-c", "for d in /sys/class/power_supply/BAT* /sys/class/power_supply/battery; do if [ -r \"$d/capacity\" ] && [ -r \"$d/status\" ]; then printf '%s|%s\\n' \"$(cat \"$d/capacity\")\" \"$(cat \"$d/status\")\"; exit 0; fi; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim()
                if (!line) {
                    root.sysPct = -1
                    root.sysStatus = ""
                    return
                }
                const idx = line.indexOf("|")
                if (idx === -1) return
                const cap = parseInt(line.slice(0, idx).trim(), 10)
                const status = line.slice(idx + 1).trim()
                root.sysPct = Number.isFinite(cap) ? Math.max(0, Math.min(100, cap)) : -1
                root.sysStatus = status
            }
        }
    }

    Timer {
        interval: 10000
        running: !root.hasUPower
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!batteryProc.running)
                batteryProc.running = true
        }
    }
}
