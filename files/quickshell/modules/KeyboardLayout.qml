import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import "../components"

Item {
    id: root
    property bool inFloatingPanel: false
    property string layoutCode: "us"
    property string keyboardName: "all"

    function activate(mouse) {
        if (mouse && mouse.button !== undefined && mouse.button !== Qt.LeftButton) return
        if (!switchProc.running)
            switchProc.running = true
    }

    implicitWidth: kbdText.implicitWidth
    implicitHeight: kbdText.implicitHeight

    function shortCode(keymap) {
        if (!keymap) return "us"
        const lower = String(keymap).toLowerCase()
        if (/\barab(ic|ian)?\b/.test(lower) || /\bara\b/.test(lower)) return "ara"
        if (/\benglish\b/.test(lower) || /\beng\b/.test(lower) || /\bus\b/.test(lower)) {
            if (/\b(uk|gb|british)\b/.test(lower)) return "gb"
            return "us"
        }
        const words = lower.match(/[a-z]+/g)
        if (words && words.length > 0 && words[0].length > 0)
            return words[0].slice(0, 3)
        const compact = lower.replace(/[^a-z]/g, "")
        return compact.length >= 2 ? compact.slice(0, 3) : "us"
    }

    Text {
        id: kbdText
        anchors.centerIn: parent
        text: root.layoutCode
        color: root.layoutCode === "ara" ? Theme.accentFoam : Theme.textSubtle
        font.pixelSize: 12
        font.family: Theme.fontFamily
        verticalAlignment: Text.AlignVCenter
    }

    Process {
        id: queryProc
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim()
                if (!raw) return
                try {
                    const data = JSON.parse(raw)
                    const keyboards = data && Array.isArray(data.keyboards) ? data.keyboards : []
                    let chosen = null
                    for (let i = 0; i < keyboards.length; i++) {
                        const kb = keyboards[i]
                        if (kb && kb.main === true) {
                            chosen = kb
                            break
                        }
                    }
                    if (!chosen) {
                        for (let i = 0; i < keyboards.length; i++) {
                            const kb = keyboards[i]
                            if (kb && typeof kb.name === "string" && kb.name.indexOf("keyd-virtual-keyboard") !== -1) {
                                chosen = kb
                                break
                            }
                        }
                    }
                    if (!chosen && keyboards.length > 0)
                        chosen = keyboards[keyboards.length - 1]
                    if (chosen) {
                        if (typeof chosen.name === "string" && chosen.name.length > 0)
                            root.keyboardName = chosen.name
                        if (typeof chosen.active_keymap === "string" && chosen.active_keymap.length > 0)
                            root.layoutCode = root.shortCode(chosen.active_keymap)
                    }
                } catch (e) {
                    // Ignore malformed hyprctl output
                }
            }
        }
    }

    Process {
        id: switchProc
        command: ["hyprctl", "switchxkblayout", "all", "next"]
        onExited: {
            if (!queryProc.running)
                queryProc.running = true
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event && event.name === "activelayout") {
                const parts = String(event.data || "").split(",")
                if (parts.length >= 2) {
                    root.keyboardName = parts[0].trim()
                    root.layoutCode = root.shortCode(parts.slice(1).join(",").trim())
                } else if (!queryProc.running) {
                    queryProc.running = true
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.inFloatingPanel
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { root.activate(mouse) }
    }

    Component.onCompleted: queryProc.running = true
}
