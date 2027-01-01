import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property var shellState: null
    property bool localMenuOpen: false
    readonly property bool menuOpen: shellState ? shellState.activePopup === "nix" : localMenuOpen

    function toggleMenu() {
        if (shellState) shellState.togglePopup("nix")
        else localMenuOpen = !localMenuOpen
    }

    function closeMenu() {
        if (shellState) shellState.closePopups("nix")
        else localMenuOpen = false
    }

    property double lastActionAt: 0
    property bool grabReady: false

    function runAction(cmd) {
        if (!cmd) return
        const now = Date.now()
        if (now - root.lastActionAt < 250) return
        root.lastActionAt = now
        Quickshell.execDetached(cmd)
        root.closeMenu()
    }

    function openSettings() {
        root.closeMenu()
        if (root.shellState) root.shellState.openPopup("settings")
    }

    function openClipboard() {
        root.closeMenu()
        if (root.shellState) root.shellState.openPopup("clip")
    }

    readonly property var menuItems: [
        { label: "settings", action: "settings" },
        { label: "clipboard", action: "clip" },
        { label: "screenshot", cmd: ["flameshot", "gui"] },
        { label: "terminal", cmd: ["ghostty"] },
        { label: "files", cmd: ["dolphin"] },
        { label: "lock", cmd: ["hyprlock"] },
        { label: "reload hyprland", cmd: ["hyprctl", "reload"] },
        { label: "rebuild system", cmd: ["ghostty", "-e", "sudo", "nixos-rebuild", "switch", "--flake", "/etc/nixos"] }
    ]

    implicitWidth: 24
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: root.menuOpen || logoMouse.containsMouse ? Theme.bgHover : "transparent"

        Image {
            anchors.centerIn: parent
            width: 20
            height: 20
            source: "file:///run/current-system/sw/share/icons/hicolor/scalable/apps/nix-snowflake.svg"
            sourceSize: Qt.size(40, 40)
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }

        MouseArea {
            id: logoMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleMenu()
        }
    }

    // Wait for the popup to appear before taking the focus grab, so a click
    // on the popup is not treated as an outside click.
    Timer {
        id: grabTimer
        interval: 80
        onTriggered: root.grabReady = root.menuOpen
    }

    PopupWindow {
        id: popup
        visible: root.menuOpen
        onVisibleChanged: {
            if (visible) {
                root.grabReady = false
                grabTimer.restart()
            } else {
                grabTimer.stop()
                root.grabReady = false
            }
        }
        anchor.item: root
        anchor.rect.x: 0
        anchor.rect.y: root.height + 6
        anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
        implicitWidth: 172
        implicitHeight: menuCol.implicitHeight + 8
        color: "transparent"

        HyprlandFocusGrab {
            windows: root.QsWindow.window ? [popup, root.QsWindow.window] : [popup]
            active: popup.visible && root.grabReady
            onCleared: root.closeMenu()
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.bgPopup
            border.color: Theme.borderOuter
            border.width: 1
            focus: popup.visible
            Keys.onEscapePressed: root.closeMenu()

            ColumnLayout {
                id: menuCol
                anchors.fill: parent
                anchors.margins: 4
                spacing: 0

                Repeater {
                    model: root.menuItems
                    delegate: Rectangle {
                        id: actionItem
                        required property var modelData
                        readonly property bool hovered: itemMouse.containsMouse
                        readonly property bool pressed: itemMouse.pressed
                        readonly property color accent: Theme.accentFoam

                        Layout.fillWidth: true
                        implicitHeight: 24
                        radius: Theme.radius
                        color: actionItem.pressed ? "#2a333d" : (actionItem.hovered ? Qt.rgba(actionItem.accent.r, actionItem.accent.g, actionItem.accent.b, 0.35) : "transparent")
                        border.color: actionItem.hovered ? actionItem.accent : "transparent"
                        border.width: actionItem.hovered ? 1 : 0

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            text: actionItem.modelData.label
                            color: actionItem.hovered ? actionItem.accent : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: actionItem.hovered ? Font.DemiBold : Font.Normal
                            verticalAlignment: Text.AlignVCenter
                        }

                        MouseArea {
                            id: itemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: {
                                if (actionItem.modelData.action === "settings")
                                    root.openSettings()
                                else if (actionItem.modelData.action === "clip")
                                    root.openClipboard()
                                else
                                    root.runAction(actionItem.modelData.cmd)
                            }
                        }
                    }
                }
            }
        }
    }
}
