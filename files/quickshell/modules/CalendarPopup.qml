import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"

PopupWindow {
    id: popup
    required property Item anchorItem
    property bool open: false
    signal closeRequested()

    visible: open
    anchor.item: anchorItem
    anchor.rect.y: anchorItem.height + 6
    anchor.rect.x: Math.round((anchorItem.width - implicitWidth) / 2)
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip

    HyprlandFocusGrab {
        windows: popup.anchorItem && popup.anchorItem.QsWindow.window
            ? [popup, popup.anchorItem.QsWindow.window]
            : [popup]
        active: popup.visible
        onCleared: popup.closeRequested()
    }

    implicitWidth: 232
    implicitHeight: contentCol.implicitHeight + 16
    color: "transparent"

    property int displayYear: new Date().getFullYear()
    property int displayMonth: new Date().getMonth()
    property string uptimeText: "--"

    function monthName(year, month) {
        return Qt.formatDate(new Date(year, month, 1), "MMMM yyyy")
    }

    function calendarCells(year, month) {
        const firstDay = new Date(year, month, 1).getDay() // 0 = Sun
        const daysInMonth = new Date(year, month + 1, 0).getDate()
        const prevDays = new Date(year, month, 0).getDate()
        const now = new Date()
        const isCurrentMonth = now.getFullYear() === year && now.getMonth() === month
        const today = now.getDate()

        let cells = []
        for (let i = firstDay - 1; i >= 0; i--) {
            cells.push({ day: prevDays - i, current: false, today: false })
        }
        for (let d = 1; d <= daysInMonth; d++) {
            cells.push({ day: d, current: true, today: isCurrentMonth && d === today })
        }
        while (cells.length < 42) {
            cells.push({ day: cells.length - (firstDay + daysInMonth) + 1, current: false, today: false })
        }
        return cells
    }

    function stepMonth(delta) {
        let m = displayMonth + delta
        let y = displayYear
        if (m < 0) { m = 11; y-- }
        else if (m > 11) { m = 0; y++ }
        displayMonth = m
        displayYear = y
    }

    onVisibleChanged: {
        if (visible) {
            const now = new Date()
            displayYear = now.getFullYear()
            displayMonth = now.getMonth()
            uptimeFile.reload()
        }
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: {
            const secs = parseFloat(text().trim().split(/\s+/)[0]) || 0
            const days = Math.floor(secs / 86400)
            const hrs = Math.floor((secs % 86400) / 3600)
            const mins = Math.floor((secs % 3600) / 60)
            popup.uptimeText = (days > 0 ? days + "d " : "") + hrs + "h " + mins + "m"
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.bgPopup
        border.color: Theme.borderOuter
        border.width: 1

        ColumnLayout {
            id: contentCol
            anchors.fill: parent
            anchors.margins: 8
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Rectangle {
                    implicitWidth: 22
                    implicitHeight: 22
                    radius: Theme.radius
                    color: prevMouse.containsMouse ? Theme.bgHover : "transparent"
                    Text { anchors.centerIn: parent; text: "<"; color: prevMouse.containsMouse ? Theme.textPrimary : Theme.textSubtle; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    MouseArea { id: prevMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: popup.stepMonth(-1) }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 22
                    radius: Theme.radius
                    color: monthMouse.containsMouse ? Theme.bgHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: popup.monthName(popup.displayYear, popup.displayMonth)
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: monthMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const now = new Date()
                            popup.displayYear = now.getFullYear()
                            popup.displayMonth = now.getMonth()
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 22
                    implicitHeight: 22
                    radius: Theme.radius
                    color: nextMouse.containsMouse ? Theme.bgHover : "transparent"
                    Text { anchors.centerIn: parent; text: ">"; color: nextMouse.containsMouse ? Theme.textPrimary : Theme.textSubtle; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    MouseArea { id: nextMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: popup.stepMonth(1) }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 7
                columnSpacing: 1
                rowSpacing: 1

                Repeater {
                    model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                    delegate: Text {
                        required property string modelData
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                Repeater {
                    model: popup.calendarCells(popup.displayYear, popup.displayMonth)
                    delegate: Rectangle {
                        id: dayCell
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 22
                        radius: Theme.radius
                        color: dayCell.modelData.today || dayMouse.containsMouse ? Theme.bgHover : "transparent"
                        border.color: dayCell.modelData.today ? "#6a707c" : "transparent"
                        border.width: dayCell.modelData.today ? 1 : 0

                        Text {
                            anchors.centerIn: parent
                            text: String(dayCell.modelData.day)
                            color: dayCell.modelData.today || dayMouse.containsMouse
                                ? Theme.textPrimary
                                : (dayCell.modelData.current ? Theme.textSubtle : Theme.textMuted)
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: dayCell.modelData.today ? Font.Bold : Font.Normal
                        }

                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.borderSubtle }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: "up " + popup.uptimeText
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }
    }
}
