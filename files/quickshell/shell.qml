import Quickshell
import QtQuick
import QtQuick.Layouts
import "modules"
import "components"

ShellRoot {
    id: shell
    ShellState { id: appState }

    PanelWindow {
        id: bar
        anchors {
            top: true
            left: true
            right: true
        }
        implicitHeight: appState.barHeight
        exclusiveZone: appState.barHeight
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: Theme.bgBar

            // Clicking empty bar space closes any open dropdown
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: appState.closePopups()
            }

            // Bottom-only 1px separator so top, left, and right edges sit completely flush
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: Theme.borderOuter
            }

            // Content area excludes the bottom 1px separator so everything centers visually
            Item {
                id: barContent
                anchors.fill: parent
                anchors.bottomMargin: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 10

                    // Left: NixOS logo + workspaces + active window title
                    RowLayout {
                        spacing: 10
                        Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
                        Layout.fillWidth: true

                        NixMenu {
                            shellState: appState
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Workspaces {
                            shellState: appState
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ActiveWindow {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.fillWidth: true
                        }
                    }

                    // Right: flat reorderable/detachable modules + power button
                    RowLayout {
                        id: rightModules
                        spacing: 2
                        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight

                        Repeater {
                            model: appState.layoutOrder
                            delegate: ModuleDropTarget {
                                required property string modelData
                                shellState: appState
                                moduleName: modelData
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }

                        PowerMenu {
                            shellState: appState
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }
                }

                // Center: clock with calendar popup
                Clock {
                    anchors.centerIn: parent
                    shellState: appState
                }

            }
        }
    }

    // Standalone settings window (opened from the NixOS icon menu)
    SettingsWindow {
        shellState: appState
    }

    Repeater {
        model: ["workspaces", "clock", "notify", "media", "weather", "clip", "tray", "kbd", "audio", "memory", "cpu", "network", "battery"]
        delegate: FloatingModule {
            required property string modelData
            shellState: appState
            moduleName: modelData
            xPos: appState.floatX(modelData, 24)
            yPos: appState.floatY(modelData, 72)
        }
    }
}
