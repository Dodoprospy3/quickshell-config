import Quickshell
import QtQuick
import QtQuick.Layouts
import "../components"
import "settings"

FloatingWindow {
    id: root
    required property var shellState
    readonly property bool open: shellState.activePopup === "settings"
    property string page: "wifi"

    readonly property var pages: [
        { id: "wifi", label: "Wi-Fi" },
        { id: "bluetooth", label: "Bluetooth" },
        { id: "notify", label: "Notifications" },
        { id: "sound", label: "Sound" },
        { id: "wallpaper", label: "Wallpaper" },
        { id: "windows", label: "Windows" },
        { id: "appearance", label: "Appearance" },
        { id: "keys", label: "Keybinds" },
        { id: "system", label: "System" }
    ]

    visible: open
    title: "Settings"
    color: Theme.bgWindow
    implicitWidth: 620
    implicitHeight: 480

    function closeWindow() {
        shellState.closePopups("settings")
    }

    Rectangle {
        id: frame
        anchors.fill: parent
        color: "transparent"
        focus: root.open
        Keys.onEscapePressed: root.closeWindow()

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Sidebar navigation
            Rectangle {
                Layout.preferredWidth: sidebarCol.implicitWidth + 24
                Layout.fillHeight: true
                color: "transparent"

                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 1
                    color: Theme.borderSubtle
                }

                ColumnLayout {
                    id: sidebarCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 12
                    spacing: 4

                    Text {
                        text: "Settings"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        Layout.bottomMargin: 6
                    }

                    Repeater {
                        model: root.pages
                        delegate: Rectangle {
                            id: navItem
                            required property var modelData
                            readonly property bool selected: root.page === modelData.id
                            readonly property bool hovered: navMouse.containsMouse

                            Layout.fillWidth: true
                            implicitWidth: navLabel.implicitWidth + 20
                            implicitHeight: 30
                            radius: Theme.radius
                            color: selected ? Theme.bgHover : (hovered ? Theme.bgHover : "transparent")
                            border.color: selected ? Theme.accentFoam : "transparent"
                            border.width: selected ? 1 : 0

                            Text {
                                id: navLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                text: navItem.modelData.label
                                color: navItem.selected ? Theme.accentFoam : (navItem.hovered ? Theme.accentFoam : Theme.textPrimary)
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: navItem.selected ? Font.DemiBold : Font.Normal
                            }

                            MouseArea {
                                id: navMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.page = navItem.modelData.id
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            // Pages
            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 14
                currentIndex: {
                    for (let i = 0; i < root.pages.length; i++) {
                        if (root.pages[i].id === root.page) return i
                    }
                    return 0
                }

                WifiPage { }
                BluetoothPage { }
                NotificationsPage { }
                AudioPage { }
                WallpaperPage { }
                WindowsPage { }
                AppearancePage { }
                KeybindsPage { }
                SystemPage { }
            }
        }
    }
}
