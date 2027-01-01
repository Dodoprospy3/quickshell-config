import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property var shellState: null
    property bool localMenuOpen: false
    readonly property bool menuOpen: shellState ? shellState.activePopup === "power" : localMenuOpen

    function toggleMenu() {
        if (shellState) shellState.togglePopup("power")
        else localMenuOpen = !localMenuOpen
    }

    function closeMenu() {
        if (shellState) shellState.closePopups("power")
        else localMenuOpen = false
    }

    property double lastActionAt: 0
    property bool grabReady: false

    function runAction(cmd) {
        // Ignore duplicate triggers (press and release) for the same click.
        const now = Date.now()
        if (now - root.lastActionAt < 250) return
        root.lastActionAt = now
        // Start the action as a detached process first, so closing the popup
        // cannot cancel it.
        Quickshell.execDetached(cmd)
        root.closeMenu()
    }

    implicitWidth: 22
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: root.menuOpen ? Theme.bgHover : (btnMouse.containsMouse ? Theme.bgHover : "transparent")
        border.color: root.menuOpen ? Theme.critical : (btnMouse.containsMouse ? "#FFFFFF" : Theme.borderOuter)
        border.width: 1

        Text {
            id: pwrText
            anchors.centerIn: parent
            text: "⏻"
            color: root.menuOpen || btnMouse.containsMouse ? Theme.critical : Theme.textMuted
            font.pixelSize: 13
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleMenu()
        }
    }

    // Wait a moment before taking the focus grab. The popup window needs time
    // to appear so Hyprland can add it to the grab. Without this, a click on
    // the popup counts as an outside click and closes the menu on press.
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
        anchor.rect.y: root.height + 6
        anchor.rect.x: root.width - implicitWidth
        anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
        implicitWidth: 116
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
                    model: [
                        { label: "lock", cmd: ["hyprlock"] },
                        { label: "logout", cmd: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()' 2>/dev/null || loginctl terminate-user \"$USER\""] },
                        { label: "reboot", cmd: ["systemctl", "reboot"] },
                        { label: "shutdown", cmd: ["systemctl", "poweroff"], danger: true }
                    ]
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
                            // Run on press, so the action still starts if the
                            // popup loses focus or closes during this click.
                            onPressed: root.runAction(actionItem.modelData.cmd)
                        }
                    }
                }
            }
        }
    }
}
