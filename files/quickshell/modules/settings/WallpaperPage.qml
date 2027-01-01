import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property var files: []
    property var folders: []
    property string selectedFolder: "all"
    property string searchText: ""
    property string currentPath: ""
    property string statusText: ""
    property bool scanning: false

    readonly property var fitModes: ["crop", "fit", "stretch"]

    readonly property var filtered: {
        const out = []
        const folder = root.selectedFolder
        const needle = root.searchText.trim().toLowerCase()
        for (let i = 0; i < root.files.length; i++) {
            const item = root.files[i]
            if (folder !== "all" && item.folder !== folder) continue
            if (needle.length > 0 && item.name.toLowerCase().indexOf(needle) === -1) continue
            out.push(item)
        }
        return out
    }

    function fileUrl(path) {
        const parts = String(path).split("/")
        const encoded = []
        for (let i = 0; i < parts.length; i++)
            encoded.push(encodeURIComponent(parts[i]))
        return "file://" + encoded.join("/")
    }

    function refresh() {
        if (scanProc.running) return
        scanning = true
        scanProc.running = true
    }

    function refreshCurrent() {
        if (queryProc.running) return
        queryProc.running = true
    }

    function apply(path) {
        if (!path) return
        root.currentPath = path
        root.statusText = "setting wallpaper…"
        Theme.setWallpaper(path)
        statusTimer.restart()
    }

    function applyRandom() {
        const list = root.filtered
        if (list.length === 0) return
        let pick = list[Math.floor(Math.random() * list.length)]
        if (list.length > 1 && pick.path === root.currentPath)
            pick = list[(list.indexOf(pick) + 1) % list.length]
        root.apply(pick.path)
    }

    onVisibleChanged: {
        if (visible) {
            refresh()
            refreshCurrent()
        }
    }

    Timer {
        id: statusTimer
        interval: 1200
        onTriggered: {
            root.refreshCurrent()
            root.statusText = ""
        }
    }

    Process {
        id: scanProc
        command: ["sh", "-c", "find -L " + root.shellQuote(Theme.wallpaperDir) + " -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' -o -iname '*.bmp' \\) 2>/dev/null | sort"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.scanning = false
                const lines = text.split("\n")
                const list = []
                const folderSet = {}
                const base = Theme.wallpaperDir.replace(/\/+$/, "") + "/"
                for (let i = 0; i < lines.length; i++) {
                    const path = lines[i].replace(/\r$/, "")
                    if (!path) continue
                    let rel = path.indexOf(base) === 0 ? path.slice(base.length) : path
                    const slash = rel.indexOf("/")
                    const folder = slash >= 0 ? rel.slice(0, slash) : "root"
                    const name = rel.slice(rel.lastIndexOf("/") + 1)
                    folderSet[folder] = true
                    list.push({ path: path, name: name, folder: folder, rel: rel })
                }
                const folders = Object.keys(folderSet).sort()
                root.folders = folders
                root.files = list
                if (root.selectedFolder !== "all" && folders.indexOf(root.selectedFolder) === -1)
                    root.selectedFolder = "all"
                if (root.currentPath.length === 0 && root.files.length > 0)
                    root.currentPath = Theme.wallpaper.length > 0 ? Theme.wallpaper : root.files[0].path
            }
        }
    }

    Process {
        id: queryProc
        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                for (let i = 0; i < lines.length; i++) {
                    const m = lines[i].match(/currently displaying: image: (.+)$/)
                    if (m) {
                        const p = m[1].trim()
                        if (p.length > 0) {
                            root.currentPath = p
                            if (root.currentPath.indexOf("/pictures/walls/") !== -1 && Theme.wallpaper.length === 0)
                                Theme.wallpaper = p
                        }
                        break
                    }
                }
            }
        }
    }

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Wallpaper"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                text: root.scanning ? "scanning…" : (root.files.length + " found")
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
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

            Rectangle {
                implicitWidth: randomLabel.implicitWidth + 16
                implicitHeight: 24
                radius: Theme.radius
                color: randomMouse.containsMouse ? Theme.bgHover : "transparent"
                border.color: randomMouse.containsMouse ? Theme.accentFoam : Theme.borderOuter
                border.width: 1

                Text {
                    id: randomLabel
                    anchors.centerIn: parent
                    text: "random"
                    color: randomMouse.containsMouse ? Theme.accentFoam : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                MouseArea {
                    id: randomMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.applyRandom()
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: root.currentPath.length > 0
                ? ("Current: " + root.currentPath.slice(root.currentPath.lastIndexOf("/") + 1))
                : "No wallpaper selected"
            color: root.statusText.length > 0 ? Theme.accentFoam : Theme.textSubtle
            font.family: Theme.fontFamily
            font.pixelSize: 11
            elide: Text.ElideMiddle
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "Fit"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }

            Repeater {
                model: root.fitModes
                delegate: Rectangle {
                    id: fitChip
                    required property string modelData
                    readonly property bool selected: Theme.wallpaperFit === modelData
                    readonly property bool hovered: fitMouse.containsMouse

                    implicitWidth: fitLabel.implicitWidth + 16
                    implicitHeight: 24
                    radius: Theme.radius
                    color: selected ? Theme.bgHover : "transparent"
                    border.color: selected ? Theme.accentFoam : (hovered ? Theme.accentFoam : Theme.borderOuter)
                    border.width: 1

                    Text {
                        id: fitLabel
                        anchors.centerIn: parent
                        text: fitChip.modelData
                        color: fitChip.selected ? Theme.accentFoam : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: fitMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Theme.setWallpaperFit(fitChip.modelData)
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Folder filter chips + name search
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
                    text: "search wallpapers…"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: {
                    const out = [{ id: "all", label: "all" }]
                    for (let i = 0; i < root.folders.length; i++)
                        out.push({ id: root.folders[i], label: root.folders[i] })
                    return out
                }
                delegate: Rectangle {
                    id: folderChip
                    required property var modelData
                    readonly property bool selected: root.selectedFolder === modelData.id
                    readonly property bool hovered: folderMouse.containsMouse

                    implicitWidth: folderLabel.implicitWidth + 14
                    implicitHeight: 22
                    radius: Theme.radius
                    color: selected ? Theme.bgHover : (hovered ? Theme.bgHover : "transparent")
                    border.color: selected ? Theme.accentFoam : (hovered ? Theme.accentFoam : Theme.borderOuter)
                    border.width: 1

                    Text {
                        id: folderLabel
                        anchors.centerIn: parent
                        text: folderChip.modelData.label
                        color: folderChip.selected ? Theme.accentFoam : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: folderMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectedFolder = folderChip.modelData.id
                    }
                }
            }
        }

        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: Math.max(120, Math.floor(width / 2))
            cellHeight: 128
            boundsBehavior: Flickable.StopAtBounds
            model: root.filtered

            delegate: Item {
                id: tile
                required property var modelData
                readonly property bool isCurrent: {
                    const cur = root.currentPath
                    const p = tile.modelData.path
                    if (cur === p) return true
                    if (cur.indexOf("/pictures/walls/") !== -1 && p.indexOf("/pictures/wallpapers/") !== -1) {
                        const tail = cur.slice(cur.indexOf("/pictures/walls/") + 16)
                        return p.endsWith("/pictures/wallpapers/" + tail)
                    }
                    return false
                }
                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    id: card
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: Theme.radius
                    color: tileMouse.containsMouse ? Theme.bgHover : Theme.bgPopup
                    border.color: tile.isCurrent ? Theme.accentFoam : (tileMouse.containsMouse ? Theme.accentGlow : Theme.borderSubtle)
                    border.width: tile.isCurrent ? 2 : 1
                    clip: true

                    Image {
                        id: thumb
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 2
                        height: parent.height - nameRow.height - 6
                        source: root.fileUrl(tile.modelData.path)
                        sourceSize.width: 360
                        sourceSize.height: 220
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        smooth: true
                        clip: true
                    }

                    Item {
                        id: nameRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 20

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 6
                            anchors.right: badge.left
                            anchors.rightMargin: 4
                            text: tile.modelData.name
                            color: tile.isCurrent ? Theme.accentFoam : Theme.textSubtle
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }

                        Text {
                            id: badge
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            visible: tile.isCurrent
                            text: "✓"
                            color: Theme.accentFoam
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                    }

                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.apply(tile.modelData.path)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: root.filtered.length === 0 && !root.scanning
                text: "No wallpapers found in " + Theme.wallpaperDir
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }
    }
}
