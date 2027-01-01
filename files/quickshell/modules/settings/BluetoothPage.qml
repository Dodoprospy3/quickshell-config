import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property bool available: true
    property bool serviceActive: false
    property bool powered: false
    property bool scanning: false
    property var devices: []
    property string statusText: ""

    function refresh() {
        if (refreshProc.running) return
        refreshProc.running = true
    }

    function togglePower() {
        powerProc.command = ["sh", "-c", "timeout 5 bluetoothctl power " + (powered ? "off" : "on") + " 2>&1"]
        powerProc.running = true
    }

    function scan() {
        if (!serviceActive || scanProc.running) return
        scanning = true
        scanProc.running = true
    }

    function toggleDevice(mac, connected) {
        if (connected) {
            actionProc.command = ["sh", "-c", "timeout 10 bluetoothctl disconnect " + mac + " 2>&1"]
            root.statusText = "disconnecting…"
        } else {
            actionProc.command = ["sh", "-c", "timeout 12 bluetoothctl pair " + mac + " 2>&1; timeout 5 bluetoothctl trust " + mac + " 2>&1; timeout 12 bluetoothctl connect " + mac + " 2>&1"]
            root.statusText = "connecting…"
        }
        actionProc.running = true
    }

    onVisibleChanged: if (visible) refresh()

    Process {
        id: refreshProc
        command: ["sh", "-c", "if ! command -v bluetoothctl >/dev/null 2>&1; then echo MISSING; exit 0; fi; echo \"SVC:$(systemctl is-active bluetooth 2>/dev/null)\"; systemctl is-active --quiet bluetooth 2>/dev/null || exit 0; echo \"POWER:$(timeout 3 bluetoothctl show 2>/dev/null | grep -m1 Powered | awk '{print $2}')\"; timeout 5 bluetoothctl devices 2>/dev/null; echo \"CONNECTED:\"; timeout 5 bluetoothctl devices Connected 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                let powered = false
                let missing = false
                let svc = ""
                const connected = {}
                let inConnected = false
                const list = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    if (line === "MISSING") {
                        missing = true
                        continue
                    }
                    if (line.indexOf("SVC:") === 0) {
                        svc = line.slice(4).trim()
                        continue
                    }
                    if (line.indexOf("POWER:") === 0) {
                        powered = line.slice(6).trim() === "yes"
                        continue
                    }
                    if (line === "CONNECTED:") {
                        inConnected = true
                        continue
                    }
                    const m = line.match(/^Device\s+([0-9A-Fa-f:]+)\s+(.*)$/)
                    if (m) {
                        const mac = m[1]
                        const name = m[2].trim()
                        if (inConnected) {
                            connected[mac] = true
                        } else {
                            list.push({ mac: mac, name: name, connected: connected[mac] === true })
                        }
                    }
                }
                for (let j = 0; j < list.length; j++) {
                    if (connected[list[j].mac]) list[j].connected = true
                }
                root.available = !missing
                root.serviceActive = svc === "active"
                root.powered = powered
                root.devices = list
            }
        }
    }

    Process {
        id: powerProc
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                if (out.length > 0) root.statusText = out.split("\n")[out.split("\n").length - 1]
            }
        }
        onExited: root.refresh()
    }

    Process {
        id: scanProc
        command: ["sh", "-c", "bluetoothctl --timeout 6 scan on >/dev/null 2>&1"]
        onExited: function(code) {
            root.scanning = false
            root.refresh()
        }
    }

    Process {
        id: actionProc
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                if (out.length > 0) root.statusText = out.split("\n")[out.split("\n").length - 1]
            }
        }
        onExited: root.refresh()
    }

    Timer {
        interval: 15000
        running: root.visible
        repeat: true
        onTriggered: root.refresh()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Bluetooth"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                visible: root.available && root.serviceActive
                text: root.scanning ? "scanning…" : "scan"
                color: Theme.accentFoam
                font.family: Theme.fontFamily
                font.pixelSize: 11
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.scan()
                }
            }
        }

        Text {
            visible: !root.available
            Layout.fillWidth: true
            text: "bluetoothctl is not installed. Add bluez to your NixOS packages to use Bluetooth."
            color: Theme.critical
            font.family: Theme.fontFamily
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        Text {
            visible: root.available && !root.serviceActive
            Layout.fillWidth: true
            text: "Bluetooth service is not running. Enable it in NixOS: add hardware.bluetooth.enable = true to /etc/nixos/configuration.nix and rebuild."
            color: Theme.warn
            font.family: Theme.fontFamily
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        RowLayout {
            visible: root.available && root.serviceActive
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.powered ? "Bluetooth on" : "Bluetooth off"
                color: root.powered ? Theme.accentFoam : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Rectangle {
                implicitWidth: toggleLabel.implicitWidth + 16
                implicitHeight: 24
                radius: Theme.radius
                color: toggleMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: Theme.borderOuter
                border.width: 1

                Text {
                    id: toggleLabel
                    anchors.centerIn: parent
                    text: root.powered ? "turn off" : "turn on"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                MouseArea {
                    id: toggleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.togglePower()
                }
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

        Flickable {
            visible: root.available && root.serviceActive
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: deviceList.implicitHeight
            clip: true

            ColumnLayout {
                id: deviceList
                width: parent.width
                spacing: 2

                Repeater {
                    model: root.devices
                    delegate: Rectangle {
                        id: devRow
                        required property var modelData
                        readonly property bool hovered: devMouse.containsMouse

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
                            anchors.right: devState.left
                            anchors.rightMargin: 8
                            text: devRow.modelData.name
                            elide: Text.ElideRight
                            color: devRow.modelData.connected ? Theme.accentFoam : (devRow.hovered ? Theme.accentFoam : Theme.textPrimary)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: devRow.modelData.connected ? Font.DemiBold : Font.Normal
                        }

                        Text {
                            id: devState
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            text: devRow.modelData.connected ? "connected" : "connect"
                            color: devRow.modelData.connected ? Theme.accentFoam : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: devMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleDevice(devRow.modelData.mac, devRow.modelData.connected)
                        }
                    }
                }

                Text {
                    visible: root.devices.length === 0
                    text: root.powered ? "no devices found" : "turn on Bluetooth to see devices"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.leftMargin: 8
                    Layout.topMargin: 8
                }
            }
        }
    }
}
