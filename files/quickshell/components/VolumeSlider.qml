import QtQuick

Rectangle {
    id: root

    property real value: 0
    property color fillColor: Theme.accentFoam
    signal setValue(real v)

    function updateFromMouse(mouse) {
        const v = Math.max(0, Math.min(1, mouse.x / Math.max(1, root.width)))
        root.setValue(v)
    }

    implicitHeight: 10
    radius: Math.min(Theme.radius, 5)
    color: Theme.bgWindow
    border.color: Theme.borderSubtle
    border.width: 1
    clip: true

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.width * Math.max(0, Math.min(1, root.value / 1.0))
        color: root.fillColor
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) { root.updateFromMouse(mouse) }
        onPositionChanged: function(mouse) { if (pressed) root.updateFromMouse(mouse) }
    }
}
