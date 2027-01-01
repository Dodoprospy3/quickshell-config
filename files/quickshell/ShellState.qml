import Quickshell
import Quickshell.Io
import QtQuick
import "components"

QtObject {
    id: root

    readonly property int barHeight: Theme.barHeight
    readonly property var defaultLayoutOrder: ["notify", "media", "weather", "clip", "tray", "kbd", "audio", "memory", "cpu", "network", "battery"]
    readonly property var detachableModules: ["workspaces", "clock", "notify", "media", "weather", "clip", "tray", "kbd", "audio", "memory", "cpu", "network", "battery"]
    readonly property var defaultPositions: ({
        workspaces: { x: 24, y: 72 },
        clock: { x: 24, y: 118 },
        media: { x: 24, y: 164 },
        notify: { x: 24, y: 210 },
        weather: { x: 24, y: 256 },
        clip: { x: 24, y: 302 },
        tray: { x: 24, y: 348 },
        kbd: { x: 24, y: 394 },
        audio: { x: 24, y: 440 },
        memory: { x: 24, y: 486 },
        cpu: { x: 24, y: 532 },
        network: { x: 24, y: 578 },
        battery: { x: 24, y: 624 }
    })

    property var layoutOrder: sanitizeOrder(defaultLayoutOrder)
    property var detached: []
    property var positions: sanitizePositions(defaultPositions)
    property string dragSource: ""
    property string dragTarget: ""
    property string activePopup: ""

    function defaultPosition(name) {
        const base = defaultPositions[name] ? defaultPositions[name] : { x: 24, y: 72 }
        return { x: base.x, y: base.y }
    }

    function sanitizePosition(name, raw, fallback) {
        const base = fallback ? fallback : defaultPosition(name)
        if (!raw || typeof raw !== "object" || Array.isArray(raw))
            return { x: base.x, y: base.y }
        const rx = Number(raw.x)
        const ry = Number(raw.y)
        const x = Number.isFinite(rx) ? Math.max(0, Math.round(rx)) : base.x
        const y = Number.isFinite(ry) ? Math.max(barHeight, Math.round(ry)) : base.y
        return { x: x, y: y }
    }

    function sanitizePositions(raw) {
        const out = {}
        const source = raw && typeof raw === "object" && !Array.isArray(raw) ? raw : {}
        for (let i = 0; i < detachableModules.length; i++) {
            const name = detachableModules[i]
            const base = defaultPositions[name]
            if (!base) continue
            out[name] = sanitizePosition(name, source[name], base)
        }
        return out
    }

    function sanitizeOrder(raw) {
        const out = []
        if (Array.isArray(raw)) {
            for (let i = 0; i < raw.length; i++) {
                const name = raw[i]
                if (typeof name === "string" && defaultLayoutOrder.indexOf(name) !== -1 && out.indexOf(name) === -1)
                    out.push(name)
            }
        }
        for (let i = 0; i < defaultLayoutOrder.length; i++) {
            const name = defaultLayoutOrder[i]
            if (out.indexOf(name) === -1)
                out.push(name)
        }
        return out
    }

    function sanitizeDetached(raw) {
        const out = []
        if (Array.isArray(raw)) {
            for (let i = 0; i < raw.length; i++) {
                const name = raw[i]
                if (typeof name === "string" && detachableModules.indexOf(name) !== -1 && out.indexOf(name) === -1)
                    out.push(name)
            }
        }
        return out
    }

    function openPopup(name) {
        activePopup = name
    }

    function togglePopup(name) {
        activePopup = (activePopup === name) ? "" : name
    }

    function closePopups(name) {
        if (name === undefined || activePopup === name)
            activePopup = ""
    }

    function isFloating(name) {
        return Array.isArray(detached) && detached.indexOf(name) !== -1
    }

    function toggleFloating(name, keepOpen) {
        if (detachableModules.indexOf(name) === -1) return
        let next = Array.isArray(detached) ? detached.slice() : []
        const i = next.indexOf(name)
        if (i === -1) next.push(name)
        else next.splice(i, 1)
        detached = next
        dragSource = ""
        dragTarget = ""
        if (!keepOpen) closePopups()
        save()
    }

    function resetLayout() {
        layoutOrder = defaultLayoutOrder.slice()
        detached = []
        positions = sanitizePositions(defaultPositions)
        dragSource = ""
        dragTarget = ""
        save()
    }

    function moveModule(name, targetName) {
        if (name === targetName) return
        let next = Array.isArray(layoutOrder) ? layoutOrder.slice() : []
        const from = next.indexOf(name)
        const to = next.indexOf(targetName)
        if (from < 0 || to < 0) return
        next.splice(from, 1)
        next.splice(to, 0, name)
        layoutOrder = next
        save()
    }

    function floatX(name, fallback) {
        const p = positions && typeof positions === "object" ? positions[name] : undefined
        const v = p ? Number(p.x) : NaN
        return Number.isFinite(v) ? Math.round(v) : fallback
    }

    function floatY(name, fallback) {
        const p = positions && typeof positions === "object" ? positions[name] : undefined
        const v = p ? Number(p.y) : NaN
        return Number.isFinite(v) ? Math.round(v) : fallback
    }

    function setFloatPosition(name, x, y, persist) {
        if (detachableModules.indexOf(name) === -1) return
        const nx = Number(x)
        const ny = Number(y)
        if (!Number.isFinite(nx) || !Number.isFinite(ny)) return
        let next = sanitizePositions(positions)
        next[name] = {
            x: Math.max(0, Math.round(nx)),
            y: Math.max(barHeight, Math.round(ny))
        }
        positions = next
        if (persist === undefined || persist) save()
    }

    function syncFromStore() {
        layoutOrder = sanitizeOrder(store.layoutOrder)
        detached = sanitizeDetached(store.detached)
        positions = sanitizePositions(store.positions)
    }

    function save() {
        store.layoutOrder = layoutOrder
        store.detached = detached
        store.positions = positions
        configFile.writeAdapter()
    }

    property FileView configFile: FileView {
        id: configView
        path: Quickshell.env("HOME") + "/.config/quickshell/functional-shell.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.syncFromStore()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound)
                root.save()
        }

        adapter: JsonAdapter {
            id: store
            property var layoutOrder: ["notify", "media", "weather", "clip", "tray", "kbd", "audio", "memory", "cpu", "network", "battery"]
            property var detached: []
            property var positions: ({
                workspaces: { x: 24, y: 72 },
                clock: { x: 24, y: 118 },
                media: { x: 24, y: 164 },
                notify: { x: 24, y: 210 },
                weather: { x: 24, y: 256 },
                clip: { x: 24, y: 302 },
                tray: { x: 24, y: 348 },
                kbd: { x: 24, y: 394 },
                audio: { x: 24, y: 440 },
                memory: { x: 24, y: 486 },
                cpu: { x: 24, y: 532 },
                network: { x: 24, y: 578 },
                battery: { x: 24, y: 624 }
            })
        }
    }
}
