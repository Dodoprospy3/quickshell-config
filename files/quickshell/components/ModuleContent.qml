import QtQuick

Loader {
    id: loader
    required property string moduleName
    required property var shellState
    property bool inFloatingPanel: false

    source: {
        if (moduleName === "workspaces") return "../modules/Workspaces.qml"
        if (moduleName === "clock") return "../modules/Clock.qml"
        if (moduleName === "media") return "../modules/Media.qml"
        if (moduleName === "weather") return "../modules/Weather.qml"
        if (moduleName === "notify") return "../modules/Notify.qml"
        if (moduleName === "clip") return "../modules/Clip.qml"
        if (moduleName === "tray") return "../modules/SystemTray.qml"
        if (moduleName === "kbd") return "../modules/KeyboardLayout.qml"
        if (moduleName === "audio") return "../modules/Audio.qml"
        if (moduleName === "memory") return "../modules/Memory.qml"
        if (moduleName === "cpu") return "../modules/Cpu.qml"
        if (moduleName === "network") return "../modules/Network.qml"
        if (moduleName === "battery") return "../modules/Battery.qml"
        return ""
    }

    function syncItem() {
        const it = loader.item
        if (!it) return
        if ("shellState" in it) it.shellState = loader.shellState
        if ("inFloatingPanel" in it) it.inFloatingPanel = loader.inFloatingPanel
    }

    onLoaded: syncItem()
    onItemChanged: syncItem()
    onShellStateChanged: syncItem()
    onInFloatingPanelChanged: syncItem()
}
