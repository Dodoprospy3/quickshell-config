import Quickshell
import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: root
    property var shellState: null
    property bool inFloatingPanel: false
    property bool localCalendarOpen: false
    property string timeText: Qt.formatDateTime(new Date(), "ddd dd MMM  HH:mm:ss")
    readonly property bool calendarOpen: shellState ? shellState.activePopup === "clock" : localCalendarOpen

    function toggleCalendar() {
        if (shellState) shellState.togglePopup("clock")
        else localCalendarOpen = !localCalendarOpen
    }

    function closeCalendar() {
        if (shellState) shellState.closePopups("clock")
        else localCalendarOpen = false
    }

    function updateTime() {
        timeText = Qt.formatDateTime(new Date(), "ddd dd MMM  HH:mm:ss")
    }

    visible: inFloatingPanel || !shellState || !shellState.isFloating("clock")
    implicitWidth: clockText.implicitWidth + (inFloatingPanel ? 0 : 16)
    implicitHeight: 24

    onVisibleChanged: {
        if (visible) updateTime()
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: root.inFloatingPanel ? "transparent" : (root.calendarOpen ? Theme.bgHover : "transparent")
        border.color: root.inFloatingPanel ? "transparent" : (root.calendarOpen ? Theme.accentTeal : Theme.borderOuter)
        border.width: root.inFloatingPanel ? 0 : 1

        Text {
            id: clockText
            anchors.centerIn: parent
            color: Theme.textPrimary
            font.pixelSize: 12
            font.weight: Font.DemiBold
            font.family: Theme.fontFamily
            verticalAlignment: Text.AlignVCenter
            text: root.timeText
        }
    }

    MouseArea {
        id: clockMouse
        property bool holdTriggered: false
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: clockMouse.holdTriggered = false
        onClicked: {
            if (clockMouse.holdTriggered) {
                clockMouse.holdTriggered = false
                return
            }
            if (!root.inFloatingPanel)
                root.toggleCalendar()
        }
        onPressAndHold: {
            if (!root.inFloatingPanel && root.shellState) {
                clockMouse.holdTriggered = true
                root.shellState.toggleFloating("clock")
            }
        }
    }

    Timer {
        interval: 1000
        running: root.visible
        repeat: true
        onTriggered: root.updateTime()
    }

    CalendarPopup {
        anchorItem: root
        open: root.calendarOpen && !root.inFloatingPanel && root.visible
        onCloseRequested: root.closeCalendar()
    }
}
