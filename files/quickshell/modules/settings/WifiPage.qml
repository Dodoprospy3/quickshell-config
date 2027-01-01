import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property bool radioEnabled: false
    property bool available: true
    property var networks: []
    property bool refreshing: false
    property string statusText: ""
    property string pendingSsid: ""
    property string pendingSecurity: ""
    property string password: ""
    property string ipAddress: ""
    property string interfaceName: ""

    function splitTerse(line) {
        const parts = []
        let cur = ""
        let escaped = false
        for (let i = 0; i < line.length; i++) {
            const ch = line.charAt(i)
            if (escaped) {
                cur += ch
                escaped = false
            } else if (ch === "\\") {
                escaped = true
            } else if (ch === ":") {
                parts.push(cur)
                cur = ""
            } else {
                cur += ch
            }
        }
        if (escaped) cur += "\\"
        parts.push(cur)
        return parts
    }

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    function refresh() {
        if (refreshProc.running) return
        refreshing = true
        refreshProc.running = true
    }

    function toggleRadio() {
        radioProc.command = ["sh", "-c", "nmcli radio wifi " + (radioEnabled ? "off" : "on") + " 2>&1"]
        radioProc.running = true
    }

    function startConnect(net) {
        pendingSsid = net.ssid
        pendingSecurity = net.security
        password = ""
        statusText = ""
    }

    function confirmConnect() {
        if (!pendingSsid) return
        let cmd = "nmcli device wifi connect " + root.shellQuote(pendingSsid)
        if (password.length > 0) {
            cmd += " password " + root.shellQuote(password)
        }
        connectProc.command = ["sh", "-c", cmd + " 2>&1"]
        connectProc.running = true
        statusText = "connecting to " + pendingSsid + "…"
    }

    function cancelConnect() {
        pendingSsid = ""
        pendingSecurity = ""
        password = ""
    }

    function disconnectCurrent() {
        disconnectProc.command = ["sh", "-c", "DEV=$(nmcli -t -f DEVICE,TYPE,STATE device status 2>/dev/null | awk -F: '$2==\"wifi\" && $3==\"connected\"{print $1; exit}'); if [ -n \"$DEV\" ]; then nmcli device disconnect \"$DEV\" 2>&1; else echo 'no active Wi-Fi connection'; fi"]
        disconnectProc.running = true
        statusText = "disconnecting…"
    }

    function copyIp() {
        if (!ipAddress) return
        copyProc.command = ["wl-copy", ipAddress]
        copyProc.running = true
    }

    onVisibleChanged: if (visible) refresh()

    Process {
        id: refreshProc
        command: ["sh", "-c", "if ! command -v nmcli >/dev/null 2>&1; then echo MISSING; exit 0; fi; echo \"RADIO:$(nmcli radio wifi 2>/dev/null)\"; DEV=$(nmcli -t -f DEVICE,TYPE,STATE device status 2>/dev/null | awk -F: '$2==\"wifi\" && $3==\"connected\"{print $1; exit}'); echo \"IFACE:$DEV\"; if [ -n \"$DEV\" ]; then echo \"IP:$(nmcli -t -f IP4.ADDRESS device show \"$DEV\" 2>/dev/null | head -n1 | cut -d: -f2- | cut -d/ -f1)\"; fi; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan auto 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.refreshing = false
                const lines = text.split("\n")
                let radio = false
                const seen = {}
                const list = []
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    if (line === "MISSING") {
                        root.available = false
                        continue
                    }
                    if (line.indexOf("RADIO:") === 0) {
                        radio = line.slice(6).trim() === "enabled"
                        continue
                    }
                    if (line.indexOf("IFACE:") === 0) {
                        root.interfaceName = line.slice(6).trim()
                        continue
                    }
                    if (line.indexOf("IP:") === 0) {
                        root.ipAddress = line.slice(3).trim()
                        continue
                    }
                    const f = root.splitTerse(line)
                    if (f.length < 4) continue
                    const ssid = f[1]
                    if (!ssid) continue
                    const sig = Number(f[2]) || 0
                    const inUse = f[0].trim() === "*"
                    const sec = f[3]
                    if (seen[ssid] !== undefined) {
                        const old = list[seen[ssid]]
                        if (inUse) old.inUse = true
                        if (sig > old.signal) old.signal = sig
                        continue
                    }
                    seen[ssid] = list.length
                    list.push({ ssid: ssid, signal: sig, security: sec, inUse: inUse })
                }
                list.sort(function(a, b) {
                    if (a.inUse !== b.inUse) return a.inUse ? -1 : 1
                    return b.signal - a.signal
                })
                root.radioEnabled = radio
                root.networks = list
            }
        }
    }

    Process {
        id: radioProc
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                if (out.length > 0) root.statusText = out.split("\n")[out.split("\n").length - 1]
            }
        }
        onExited: root.refresh()
    }

    Process {
        id: connectProc
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                root.statusText = out.length > 0 ? out.split("\n")[out.split("\n").length - 1] : ""
                root.cancelConnect()
            }
        }
        onExited: root.refresh()
    }

    Process {
        id: disconnectProc
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                root.statusText = out.length > 0 ? out.split("\n")[out.split("\n").length - 1] : ""
            }
        }
        onExited: root.refresh()
    }

    Process {
        id: copyProc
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
                text: "Wi-Fi"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                text: root.refreshing ? "scanning…" : "refresh"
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
            visible: !root.available
            text: "nmcli is not installed or not available."
            color: Theme.critical
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }

        RowLayout {
            visible: root.available
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.radioEnabled ? "Wi-Fi on" : "Wi-Fi off"
                color: root.radioEnabled ? Theme.accentFoam : Theme.textMuted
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
                    text: root.radioEnabled ? "turn off" : "turn on"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                MouseArea {
                    id: toggleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleRadio()
                }
            }
        }

        RowLayout {
            visible: root.available && root.ipAddress.length > 0
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "IP"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }

            Text {
                Layout.fillWidth: true
                text: root.ipAddress + (root.interfaceName.length > 0 ? "  (" + root.interfaceName + ")" : "")
                color: Theme.accentFoam
                font.family: Theme.fontFamily
                font.pixelSize: 12
                elide: Text.ElideRight
            }

            Text {
                text: "copy"
                color: copyMouse.containsMouse ? Theme.textPrimary : Theme.accentFoam
                font.family: Theme.fontFamily
                font.pixelSize: 11
                MouseArea {
                    id: copyMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.copyIp()
                }
            }
        }

        Rectangle {
            visible: root.pendingSsid.length > 0
            Layout.fillWidth: true
            color: Theme.bgHover
            radius: Theme.radius
            border.color: Theme.accentFoam
            border.width: 1
            implicitHeight: connectCol.implicitHeight + 16

            ColumnLayout {
                id: connectCol
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                Text {
                    text: "connect to " + root.pendingSsid
                    color: Theme.accentFoam
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    visible: root.pendingSecurity.length > 0 && root.pendingSecurity !== "--"
                    Layout.fillWidth: true
                    implicitHeight: 28
                    radius: Theme.radius
                    color: Theme.bgWindow
                    border.color: Theme.borderOuter
                    border.width: 1

                    TextInput {
                        id: passwordInput
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        onTextChanged: root.password = text
                        Keys.onReturnPressed: root.confirmConnect()
                    }

                    Text {
                        visible: passwordInput.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        text: "password"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }

                RowLayout {
                    spacing: 8
                    Rectangle {
                        implicitWidth: connectLabel.implicitWidth + 16
                        implicitHeight: 24
                        radius: Theme.radius
                        color: connectMouse.containsMouse ? Theme.bgHover : "transparent"
                        border.color: Theme.accentFoam
                        border.width: 1
                        Text {
                            id: connectLabel
                            anchors.centerIn: parent
                            text: "connect"
                            color: Theme.accentFoam
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                        MouseArea {
                            id: connectMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.confirmConnect()
                        }
                    }
                    Rectangle {
                        implicitWidth: cancelLabel.implicitWidth + 16
                        implicitHeight: 24
                        radius: Theme.radius
                        color: cancelMouse.containsMouse ? Theme.bgHover : "transparent"
                        border.color: Theme.borderOuter
                        border.width: 1
                        Text {
                            id: cancelLabel
                            anchors.centerIn: parent
                            text: "cancel"
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                        MouseArea {
                            id: cancelMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.cancelConnect()
                        }
                    }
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
            visible: root.available
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: netList.implicitHeight
            clip: true

            ColumnLayout {
                id: netList
                width: parent.width
                spacing: 2

                Repeater {
                    model: root.networks
                    delegate: Rectangle {
                        id: netRow
                        required property var modelData
                        readonly property bool hovered: netMouse.containsMouse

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
                            anchors.right: signalText.left
                            anchors.rightMargin: 8
                            text: netRow.modelData.ssid
                            elide: Text.ElideRight
                            color: netRow.modelData.inUse ? Theme.accentFoam : (netRow.hovered ? Theme.accentFoam : Theme.textPrimary)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: netRow.modelData.inUse ? Font.DemiBold : Font.Normal
                        }

                        Text {
                            id: signalText
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            text: ((netRow.modelData.security === "--" || netRow.modelData.security === "") ? "open" : "locked") + "  " + netRow.modelData.signal + "%"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: netMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (netRow.modelData.inUse) root.disconnectCurrent()
                                else root.startConnect(netRow.modelData)
                            }
                        }
                    }
                }

                Text {
                    visible: root.networks.length === 0 && !root.refreshing
                    text: "no networks found"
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
