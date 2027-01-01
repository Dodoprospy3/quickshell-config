import QtQuick
import QtQuick.Layouts

Item {
    id: root
    required property var shellState
    required property string moduleName

    readonly property bool contentVisible: !contentLoader.item || contentLoader.item.visible
    readonly property bool isBorderless: moduleName === "tray"
    readonly property bool isDragSource: shellState.dragSource === moduleName
    readonly property bool isDropTarget: shellState.dragTarget === moduleName && shellState.dragSource !== moduleName
    readonly property bool insertAfter: {
        if (!isDropTarget) return false
        const from = shellState.layoutOrder.indexOf(shellState.dragSource)
        const to = shellState.layoutOrder.indexOf(moduleName)
        return from >= 0 && to >= 0 && from < to
    }

    property bool isDragging: false
    property bool suppressClick: false
    property real pressX: 0
    property int pressButton: Qt.NoButton

    implicitWidth: content.implicitWidth
    implicitHeight: 24
    visible: !shellState.isFloating(moduleName) && contentVisible

    Rectangle {
        id: content
        anchors.fill: parent
        implicitWidth: body.implicitWidth + (root.isBorderless ? 0 : 12)
        implicitHeight: 24
        radius: Theme.radius
        color: root.isDragSource
            ? Theme.bgHover
            : (root.isDropTarget || (!root.isBorderless && dragger.containsMouse) ? Theme.bgHover : "transparent")
        border.color: root.isDragSource
            ? Theme.accentTeal
            : (root.isDropTarget || (!root.isBorderless && dragger.containsMouse) ? "#6a707c" : (root.isBorderless ? "transparent" : Theme.borderOuter))
        border.width: root.isBorderless && !root.isDragSource && !root.isDropTarget ? 0 : 1

        // Insertion indicator on the exact side where the module will land
        Rectangle {
            visible: root.isDropTarget
            anchors.left: root.insertAfter ? undefined : parent.left
            anchors.right: root.insertAfter ? parent.right : undefined
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 2
            color: Theme.accentGlow
        }

        MouseArea {
            id: dragger
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: root.isDragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

            onPressed: function(mouse) {
                root.pressX = mouse.x
                root.pressButton = mouse.button
                root.isDragging = false
                root.suppressClick = false
            }

            onPositionChanged: function(mouse) {
                if (!pressed || root.pressButton !== Qt.LeftButton) return
                if (!root.isDragging && Math.abs(mouse.x - root.pressX) >= 6) {
                    root.isDragging = true
                    root.suppressClick = true
                    root.shellState.dragSource = root.moduleName
                }
                if (root.isDragging && root.parent) {
                    const px = dragger.mapToItem(root.parent, mouse.x, 0).x
                    let found = ""
                    const kids = root.parent.children
                    for (let i = 0; i < kids.length; i++) {
                        const k = kids[i]
                        if (!k || !k.visible || !k.moduleName || k === root) continue
                        if (px >= k.x && px <= k.x + k.width) {
                            found = k.moduleName
                            break
                        }
                    }
                    root.shellState.dragTarget = found
                }
            }

            onPressAndHold: {
                if (root.pressButton !== Qt.LeftButton) return
                if (!root.isDragging) {
                    root.suppressClick = true
                    root.shellState.toggleFloating(root.moduleName)
                }
            }

            onReleased: {
                if (root.isDragging) {
                    const target = root.shellState.dragTarget
                    if (target && target !== root.moduleName)
                        root.shellState.moveModule(root.moduleName, target)
                    root.shellState.dragSource = ""
                    root.shellState.dragTarget = ""
                    root.isDragging = false
                    root.suppressClick = true
                }
            }

            onCanceled: {
                root.shellState.dragSource = ""
                root.shellState.dragTarget = ""
                root.isDragging = false
                root.suppressClick = false
            }

            onClicked: function(mouse) {
                if (root.suppressClick) {
                    root.suppressClick = false
                    return
                }
                if (root.moduleName !== "tray" && root.shellState)
                    root.shellState.closePopups()
                const item = contentLoader.item
                if (!root.isDragging && item && typeof item.activate === "function")
                    item.activate(mouse)
            }

            onWheel: function(wheel) {
                const item = contentLoader.item
                if (item && typeof item.handleWheel === "function")
                    item.handleWheel(wheel)
            }
        }

        RowLayout {
            id: body
            anchors.centerIn: parent
            spacing: 4

            ModuleContent {
                id: contentLoader
                Layout.alignment: Qt.AlignVCenter
                moduleName: root.moduleName
                shellState: root.shellState
                inFloatingPanel: false
                active: !root.shellState.isFloating(root.moduleName)
            }
        }
    }
}
