import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property var binds: []
    property string searchText: ""

    readonly property var filtered: {
        const needle = root.searchText.trim().toLowerCase()
        if (needle.length === 0) return root.binds
        const out = []
        for (let i = 0; i < root.binds.length; i++) {
            const b = root.binds[i]
            if (b.keys.toLowerCase().indexOf(needle) !== -1 || b.action.toLowerCase().indexOf(needle) !== -1)
                out.push(b)
        }
        return out
    }

    function parseBinds(raw) {
        const lines = raw.split("\n")
        const out = []
        const seen = {}
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i]
            const m = line.match(/hl\.bind\(\s*"([^"]+)"\s*,\s*(.+?)\s*\)\s*$/)
            if (!m) continue
            const keys = m[1].trim()
            let action = m[2].trim()
            if (action.length > 120) action = action.slice(0, 119) + "…"
            const key = keys + "|" + action
            if (seen[key]) continue
            seen[key] = true
            out.push({ keys: keys, action: action })
        }
        return out
    }

    FileView {
        id: hyprFile
        path: Quickshell.env("HOME") + "/.config/hypr/hyprland.lua"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.binds = root.parseBinds(text())
        onLoadFailed: root.binds = []
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Keybinds"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                text: root.filtered.length + " / " + root.binds.length
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 28
            radius: Theme.radius
            color: Theme.bgPopup
            border.color: searchInput.activeFocus ? Theme.accentFoam : Theme.borderOuter
            border.width: 1

            TextInput {
                id: searchInput
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.textPrimary
                selectionColor: Theme.accentTeal
                selectedTextColor: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 12
                clip: true
                onTextChanged: root.searchText = text

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "search keybinds…"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }
        }

        Flickable {
            id: listFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: bindCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: bindCol
                width: listFlick.width
                spacing: 2

                Repeater {
                    model: root.filtered
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: bindRow.implicitHeight + 8
                        radius: Theme.radius
                        color: bindMouse.containsMouse ? Theme.bgHover : "transparent"
                        border.color: bindMouse.containsMouse ? Theme.accentFoam : "transparent"
                        border.width: bindMouse.containsMouse ? 1 : 0

                        RowLayout {
                            id: bindRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: 6
                            spacing: 10

                            Text {
                                Layout.preferredWidth: 148
                                text: modelData.keys
                                color: Theme.accentFoam
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.action
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                maximumLineCount: 2
                                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                            }
                        }

                        MouseArea {
                            id: bindMouse
                            anchors.fill: parent
                            hoverEnabled: true
                        }
                    }
                }

                Text {
                    visible: root.filtered.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: root.binds.length === 0 ? "No keybinds found in hyprland.lua." : "No matching keybinds."
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }
        }
    }
}
