import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property var shellState: null
    property bool inFloatingPanel: false

    property var activeMenuItem: null
    property Item activeMenuAnchor: null
    property var currentMenu: null
    property string currentMenuTitle: ""
    property var menuStack: []

    property var hoveredItem: null
    property Item hoveredAnchor: null
    property bool tooltipOpen: false
    property bool grabReady: false

    readonly property int itemCount: SystemTray.items && SystemTray.items.values
        ? SystemTray.items.values.length
        : 0

    visible: inFloatingPanel || itemCount > 0
    implicitWidth: trayRow.implicitWidth
    implicitHeight: 24

    function cleanLabel(text) {
        if (!text) return ""
        return String(text).replace(/&&/g, "\u0000").replace(/&/g, "").replace(/\u0000/g, "&")
    }

    function openMenu(item, anchor) {
        if (!item || !item.hasMenu || !item.menu) return
        if (activeMenuItem === item && activeMenuAnchor === anchor) {
            closeMenu()
            return
        }
        hideTooltip()
        menuStack = []
        activeMenuItem = item
        activeMenuAnchor = anchor
        currentMenuTitle = item.title || item.tooltipTitle || ""
        currentMenu = item.menu
        grabReady = false
        grabTimer.restart()
        if (shellState) shellState.openPopup("tray")
    }

    function closeMenu() {
        grabTimer.stop()
        grabReady = false
        activeMenuItem = null
        activeMenuAnchor = null
        menuStack = []
        currentMenuTitle = ""
        currentMenu = null
        if (shellState) shellState.closePopups("tray")
    }

    Connections {
        target: root.shellState
        function onActivePopupChanged() {
            if (root.shellState && root.shellState.activePopup !== "tray" && root.activeMenuItem !== null)
                root.closeMenu()
        }
    }

    function openSubmenu(entry) {
        if (!entry || !entry.hasChildren) return
        let next = menuStack.slice()
        next.push({ menu: currentMenu, title: currentMenuTitle })
        menuStack = next
        currentMenuTitle = cleanLabel(entry.text)
        currentMenu = entry
    }

    function goBackMenu() {
        if (menuStack.length === 0) return
        let next = menuStack.slice()
        const prev = next.pop()
        menuStack = next
        currentMenuTitle = prev.title
        currentMenu = prev.menu
    }

    function scheduleTooltip(item, anchor) {
        if (activeMenuItem !== null) return
        const title = item ? (item.tooltipTitle || item.title || "") : ""
        if (!title) {
            hideTooltip()
            return
        }
        hoveredItem = item
        hoveredAnchor = anchor
        tooltipOpen = false
        tooltipTimer.restart()
    }

    function hideTooltip(anchor) {
        if (anchor && hoveredAnchor !== anchor) return
        tooltipTimer.stop()
        tooltipOpen = false
        hoveredItem = null
        hoveredAnchor = null
    }

    Timer {
        id: tooltipTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (root.hoveredItem && root.hoveredAnchor && root.activeMenuItem === null)
                root.tooltipOpen = true
        }
    }

    // Wait for the popup window to appear before taking the focus grab.
    // Otherwise the first click in the menu counts as an outside click and
    // closes it.
    Timer {
        id: grabTimer
        interval: 80
        repeat: false
        onTriggered: root.grabReady = root.activeMenuItem !== null && root.currentMenu !== null
    }

    RowLayout {
        id: trayRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        spacing: 2

        Repeater {
            model: SystemTray.items
            delegate: Item {
                id: trayItem
                required property var modelData

                readonly property bool isMenuOpen: root.activeMenuItem === modelData && root.activeMenuAnchor === trayItem
                readonly property bool isPassive: modelData.status === Status.Passive
                readonly property bool needsAttention: modelData.status === Status.NeedsAttention

                implicitWidth: 24
                implicitHeight: 24
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radius
                    color: trayItem.isMenuOpen || iconMouse.containsMouse
                        ? Theme.bgHover
                        : "transparent"
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: trayItem.modelData.icon
                    mipmap: true
                    asynchronous: true
                    opacity: trayItem.isPassive ? 0.72 : 1.0
                }

                Rectangle {
                    visible: trayItem.needsAttention
                    width: 5
                    height: 5
                    radius: 2.5
                    color: Theme.critical
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 2
                    anchors.rightMargin: 2
                }

                MouseArea {
                    id: iconMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                    onEntered: root.scheduleTooltip(trayItem.modelData, trayItem)
                    onExited: root.hideTooltip(trayItem)

                    onClicked: function(mouse) {
                        root.hideTooltip(trayItem)
                        if (mouse.button === Qt.LeftButton) {
                            if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu) {
                                root.openMenu(trayItem.modelData, trayItem)
                            } else {
                                root.closeMenu()
                                if (root.shellState) root.shellState.closePopups()
                                trayItem.modelData.activate()
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            root.closeMenu()
                            if (root.shellState) root.shellState.closePopups()
                            trayItem.modelData.secondaryActivate()
                        } else if (mouse.button === Qt.RightButton) {
                            if (trayItem.modelData.hasMenu) {
                                root.openMenu(trayItem.modelData, trayItem)
                            } else {
                                root.closeMenu()
                                if (root.shellState) root.shellState.closePopups()
                            }
                        }
                    }

                    onWheel: function(wheel) {
                        if (wheel.angleDelta.y !== 0)
                            trayItem.modelData.scroll(wheel.angleDelta.y, false)
                        else if (wheel.angleDelta.x !== 0)
                            trayItem.modelData.scroll(wheel.angleDelta.x, true)
                    }
                }

                Component.onDestruction: {
                    if (root.activeMenuAnchor === trayItem)
                        root.closeMenu()
                    root.hideTooltip(trayItem)
                }
            }
        }
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.currentMenu
    }

    PopupWindow {
        id: tooltipPopup
        visible: root.tooltipOpen && root.hoveredItem !== null && root.hoveredAnchor !== null && root.activeMenuItem === null
        anchor.item: root.hoveredAnchor
        anchor.rect.x: root.hoveredAnchor ? Math.round((root.hoveredAnchor.width - implicitWidth) / 2) : 0
        anchor.rect.y: root.hoveredAnchor ? root.hoveredAnchor.height + 6 : 0
        anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
        implicitWidth: Math.min(260, tooltipCol.implicitWidth + 12)
        implicitHeight: tooltipCol.implicitHeight + 8
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.bgPopup
            border.color: Theme.borderOuter
            border.width: 1

            ColumnLayout {
                id: tooltipCol
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                anchors.topMargin: 4
                anchors.bottomMargin: 4
                spacing: 1

                Text {
                    text: root.hoveredItem ? (root.hoveredItem.tooltipTitle || root.hoveredItem.title || "") : ""
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.maximumWidth: 248
                    elide: Text.ElideRight
                }

                Text {
                    readonly property string titleStr: root.hoveredItem ? (root.hoveredItem.tooltipTitle || root.hoveredItem.title || "") : ""
                    readonly property string descStr: root.hoveredItem ? (root.hoveredItem.tooltipDescription || "") : ""
                    visible: descStr.length > 0 && descStr !== titleStr
                    text: descStr
                    color: Theme.textSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    Layout.maximumWidth: 248
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
            }
        }
    }

    PopupWindow {
        id: menuPopup
        visible: root.activeMenuItem !== null && root.activeMenuAnchor !== null && root.currentMenu !== null
        anchor.item: root.activeMenuAnchor
        anchor.rect.x: root.activeMenuAnchor ? Math.round((root.activeMenuAnchor.width - implicitWidth) / 2) : 0
        anchor.rect.y: root.activeMenuAnchor ? root.activeMenuAnchor.height + 6 : 0
        anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
        implicitWidth: Math.max(156, Math.min(300, menuCol.implicitWidth + 8))
        implicitHeight: menuCol.implicitHeight + 8
        color: "transparent"

        onVisibleChanged: {
            if (visible) {
                root.grabReady = false
                grabTimer.restart()
            } else {
                grabTimer.stop()
                root.grabReady = false
            }
        }

        HyprlandFocusGrab {
            windows: root.activeMenuAnchor && root.activeMenuAnchor.QsWindow.window
                ? [menuPopup, root.activeMenuAnchor.QsWindow.window]
                : [menuPopup]
            active: menuPopup.visible && root.grabReady
            onCleared: root.closeMenu()
        }

        readonly property bool hasLeadingColumn: {
            const kids = menuOpener.children && menuOpener.children.values
                ? menuOpener.children.values
                : []
            for (let i = 0; i < kids.length; i++) {
                const entry = kids[i]
                if (!entry || entry.isSeparator) continue
                if (entry.buttonType !== QsMenuButtonType.None || (entry.icon && entry.icon.length > 0))
                    return true
            }
            return false
        }

        Rectangle {
            id: menuFrame
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.bgPopup
            border.color: Theme.borderOuter
            border.width: 1
            focus: menuPopup.visible
            Keys.onEscapePressed: root.closeMenu()

            ColumnLayout {
                id: menuCol
                anchors.fill: parent
                anchors.margins: 4
                spacing: 0

                // Submenu back button when drilled into a nested menu
                Rectangle {
                    visible: root.menuStack.length > 0
                    Layout.fillWidth: true
                    implicitWidth: backRow.implicitWidth + 16
                    implicitHeight: 24
                    radius: Theme.radius
                    color: backMouse.containsMouse ? Theme.bgHover : "transparent"
                    border.color: backMouse.containsMouse ? Theme.borderOuter : "transparent"
                    border.width: backMouse.containsMouse ? 1 : 0

                    RowLayout {
                        id: backRow
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            text: "<"
                            color: Theme.textSubtle
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            verticalAlignment: Text.AlignVCenter
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: root.currentMenuTitle || "back"
                            color: Theme.textSubtle
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goBackMenu()
                    }
                }

                Rectangle {
                    visible: root.menuStack.length > 0
                    Layout.fillWidth: true
                    Layout.topMargin: 3
                    Layout.bottomMargin: 3
                    implicitHeight: 1
                    color: Theme.borderSubtle
                }

                Repeater {
                    model: menuOpener.children
                    delegate: Item {
                        id: entryWrapper
                        required property var modelData
                        readonly property bool isSep: Boolean(modelData && modelData.isSeparator)
                        readonly property bool isEnabled: Boolean(modelData && modelData.enabled)
                        readonly property bool hasSub: Boolean(modelData && modelData.hasChildren)
                        readonly property bool hasCheck: Boolean(modelData && modelData.buttonType !== QsMenuButtonType.None)
                        readonly property bool hasIcon: Boolean(modelData && modelData.icon && modelData.icon.length > 0)

                        Layout.fillWidth: true
                        implicitWidth: isSep ? 120 : rowContent.implicitWidth + 16
                        implicitHeight: isSep ? 5 : 24

                        Rectangle {
                            visible: entryWrapper.isSep
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            height: 1
                            color: Theme.borderSubtle
                        }

                        Rectangle {
                            visible: !entryWrapper.isSep
                            anchors.fill: parent
                            radius: Theme.radius
                            color: entryWrapper.isEnabled && entryMouse.containsMouse
                                ? Theme.bgHover
                                : "transparent"
                            border.color: entryWrapper.isEnabled && entryMouse.containsMouse
                                ? Theme.borderOuter
                                : "transparent"
                            border.width: entryWrapper.isEnabled && entryMouse.containsMouse ? 1 : 0

                            RowLayout {
                                id: rowContent
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8

                                Item {
                                    visible: menuPopup.hasLeadingColumn
                                    implicitWidth: 16
                                    implicitHeight: 16
                                    Layout.alignment: Qt.AlignVCenter

                                    Text {
                                        visible: entryWrapper.hasCheck
                                        anchors.centerIn: parent
                                        text: {
                                            if (!entryWrapper.modelData) return ""
                                            if (entryWrapper.modelData.checkState === Qt.PartiallyChecked) return "–"
                                            if (entryWrapper.modelData.checkState !== Qt.Checked) return ""
                                            return entryWrapper.modelData.buttonType === QsMenuButtonType.RadioButton ? "•" : "✓"
                                        }
                                        color: entryWrapper.isEnabled ? Theme.textPrimary : Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        verticalAlignment: Text.AlignVCenter
                                    }

                                    IconImage {
                                        visible: !entryWrapper.hasCheck && entryWrapper.hasIcon
                                        anchors.centerIn: parent
                                        implicitSize: 14
                                        source: entryWrapper.modelData ? entryWrapper.modelData.icon : ""
                                        mipmap: true
                                        asynchronous: true
                                        opacity: entryWrapper.isEnabled ? 1.0 : 0.45
                                    }
                                }

                                Text {
                                    text: root.cleanLabel(entryWrapper.modelData ? entryWrapper.modelData.text : "")
                                    color: entryWrapper.isEnabled ? Theme.textPrimary : Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    Layout.maximumWidth: 260
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    visible: entryWrapper.hasSub
                                    text: "▸"
                                    color: entryWrapper.isEnabled ? Theme.textSubtle : Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    verticalAlignment: Text.AlignVCenter
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                hoverEnabled: entryWrapper.isEnabled
                                cursorShape: entryWrapper.isEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (!entryWrapper.isEnabled || !entryWrapper.modelData) return
                                    if (entryWrapper.hasSub) {
                                        root.openSubmenu(entryWrapper.modelData)
                                    } else {
                                        entryWrapper.modelData.triggered()
                                        root.closeMenu()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
