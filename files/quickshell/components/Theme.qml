pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property string mode: "dark"
    readonly property bool lightMode: mode === "light"
    property string preset: "default"
    property bool saving: false
    property bool themeSynced: false

    readonly property var presetOrder: ["default", "rose-pine", "tokyonight", "kanagawa", "gruvbox", "vague", "nord", "catppuccin"]

    readonly property var presets: ({
        "default": {
            name: "Default",
            accents: { teal: "#326e5f", cyan: "#275d73", glow: "#4fa894", foam: "#7ab8c9" },
            dark: { bgBar: "#e60e1014", bgHover: "#eb333b49", bgPopup: "#f211141a", bgWindow: "#11141a", borderOuter: "#4a4e57", borderSubtle: "#2c3038", textPrimary: "#e6e9ed", textSubtle: "#9aa2ad", textMuted: "#6c737d", warn: "#e0af68", critical: "#e06c75" },
            light: { bgBar: "#e6f2f4f7", bgHover: "#dce9f0f5", bgPopup: "#eef4f6fa", bgWindow: "#f7f9fa", borderOuter: "#b8bec6", borderSubtle: "#d9dfe5", textPrimary: "#1e2329", textSubtle: "#5a6470", textMuted: "#8a94a0", warn: "#a67c00", critical: "#c94f63" }
        },
        "rose-pine": {
            name: "Rosé Pine",
            accents: { teal: "#31748f", cyan: "#286983", glow: "#56949f", foam: "#907aa9" },
            dark: { bgBar: "#e6191724", bgHover: "#eb26233a", bgPopup: "#f21f1d2e", bgWindow: "#191724", borderOuter: "#403d52", borderSubtle: "#26233a", textPrimary: "#e0def4", textSubtle: "#908caa", textMuted: "#6e6a86", warn: "#f6c177", critical: "#eb6f92" },
            light: { bgBar: "#e6faf4ed", bgHover: "#ebf2e9e1", bgPopup: "#f2fffaf3", bgWindow: "#faf4ed", borderOuter: "#d0c9d6", borderSubtle: "#dfd8e3", textPrimary: "#575279", textSubtle: "#797593", textMuted: "#9893a5", warn: "#ea9d34", critical: "#b4637a" }
        },
        "tokyonight": {
            name: "Tokyo Night",
            accents: { teal: "#3d59a1", cyan: "#2e7de9", glow: "#7aa2f7", foam: "#5b8dd9" },
            dark: { bgBar: "#e61a1b26", bgHover: "#eb292e42", bgPopup: "#f224283b", bgWindow: "#1a1b26", borderOuter: "#3b4261", borderSubtle: "#292e42", textPrimary: "#c0caf5", textSubtle: "#9aa5ce", textMuted: "#565f89", warn: "#e0af68", critical: "#f7768e" },
            light: { bgBar: "#e6e1e2e7", bgHover: "#ebc4c8da", bgPopup: "#f2d0d2dc", bgWindow: "#e1e2e7", borderOuter: "#a8aecb", borderSubtle: "#c4c8da", textPrimary: "#3760bf", textSubtle: "#6172b0", textMuted: "#848cb5", warn: "#8c6c3e", critical: "#f52a65" }
        },
        "kanagawa": {
            name: "Kanagawa",
            accents: { teal: "#4d699b", cyan: "#6693bf", glow: "#7e9cd8", foam: "#7fb4ca" },
            dark: { bgBar: "#e61f1f28", bgHover: "#eb363646", bgPopup: "#f22a2a37", bgWindow: "#1f1f28", borderOuter: "#54546d", borderSubtle: "#363646", textPrimary: "#dcd7ba", textSubtle: "#c8c093", textMuted: "#727169", warn: "#e6c384", critical: "#e46876" },
            light: { bgBar: "#e6f2ecbc", bgHover: "#ebe5ddb0", bgPopup: "#f2f5f0d5", bgWindow: "#f2ecbc", borderOuter: "#c9c39e", borderSubtle: "#ddd6ae", textPrimary: "#545464", textSubtle: "#6a6a78", textMuted: "#8a8980", warn: "#77713f", critical: "#c84053" }
        },
        "gruvbox": {
            name: "Gruvbox",
            accents: { teal: "#458588", cyan: "#076678", glow: "#83a598", foam: "#8ec07c" },
            dark: { bgBar: "#e6282828", bgHover: "#eb3c3836", bgPopup: "#f232302f", bgWindow: "#282828", borderOuter: "#665c54", borderSubtle: "#3c3836", textPrimary: "#ebdbb2", textSubtle: "#d5c4a1", textMuted: "#928374", warn: "#fabd2f", critical: "#fb4934" },
            light: { bgBar: "#e6fbf1c7", bgHover: "#ebebdbb2", bgPopup: "#f2f9f5d7", bgWindow: "#fbf1c7", borderOuter: "#bdae93", borderSubtle: "#d5c4a1", textPrimary: "#3c3836", textSubtle: "#504945", textMuted: "#928374", warn: "#b57614", critical: "#9d0006" }
        },
        "vague": {
            name: "Vague",
            accents: { teal: "#4a5f7a", cyan: "#5d6f9e", glow: "#7e9cd8", foam: "#8f7fd6" },
            dark: { bgBar: "#e6141415", bgHover: "#eb252530", bgPopup: "#f21c1c1f", bgWindow: "#141415", borderOuter: "#4a4a5a", borderSubtle: "#252530", textPrimary: "#cdcdcd", textSubtle: "#a0a0b0", textMuted: "#606079", warn: "#f3be7c", critical: "#d8647e" },
            light: { bgBar: "#e6f5f5f7", bgHover: "#ebe4e4ea", bgPopup: "#f2ebebf0", bgWindow: "#f5f5f7", borderOuter: "#b4b4c2", borderSubtle: "#d4d4dc", textPrimary: "#252530", textSubtle: "#4a4a59", textMuted: "#80808f", warn: "#a06a20", critical: "#c04860" }
        },
        "nord": {
            name: "Nord",
            accents: { teal: "#5e81ac", cyan: "#4c6a92", glow: "#88c0d0", foam: "#8fbcbb" },
            dark: { bgBar: "#e62e3440", bgHover: "#eb434c5e", bgPopup: "#f23b4252", bgWindow: "#2e3440", borderOuter: "#4c566a", borderSubtle: "#434c5e", textPrimary: "#eceff4", textSubtle: "#d8dee9", textMuted: "#7b88a1", warn: "#ebcb8b", critical: "#bf616a" },
            light: { bgBar: "#e6eceff4", bgHover: "#ebd8dee9", bgPopup: "#f2e5e9f0", bgWindow: "#eceff4", borderOuter: "#b8c0cf", borderSubtle: "#d8dee9", textPrimary: "#2e3440", textSubtle: "#4c566a", textMuted: "#7b88a1", warn: "#b58a3a", critical: "#bf616a" }
        },
        "catppuccin": {
            name: "Catppuccin",
            accents: { teal: "#3d6b8a", cyan: "#2f6f7e", glow: "#89b4fa", foam: "#7287fd" },
            dark: { bgBar: "#e61e1e2e", bgHover: "#eb313244", bgPopup: "#f2181825", bgWindow: "#1e1e2e", borderOuter: "#585b70", borderSubtle: "#313244", textPrimary: "#cdd6f4", textSubtle: "#a6adc8", textMuted: "#7f849c", warn: "#f9e2af", critical: "#f38ba8" },
            light: { bgBar: "#e6eff1f5", bgHover: "#ebdce0e8", bgPopup: "#f2e6e9ef", bgWindow: "#eff1f5", borderOuter: "#bcc0cc", borderSubtle: "#ccd0da", textPrimary: "#4c4f69", textSubtle: "#5c5f77", textMuted: "#8c8fa1", warn: "#df8e1d", critical: "#d20f39" }
        }
    })

    // Matched to ~/.config/hypr/hyprland.lua (active_border #326e5f/#275d73, inactive #595959aa)
    property color bgBar: "#e60e1014"
    property color bgHover: "#eb333b49"
    property color bgPopup: "#f211141a"
    // Opaque background for standalone app windows
    property color bgWindow: "#11141a"

    property color borderOuter: "#4a4e57"
    property color borderSubtle: "#2c3038"

    property color accentTeal: "#326e5f"
    property color accentCyan: "#275d73"
    property color accentGlow: "#4fa894"
    property color accentFoam: "#7ab8c9"

    property color textPrimary: "#e6e9ed"
    property color textSubtle: "#9aa2ad"
    property color textMuted: "#6c737d"
    property color warn: "#e0af68"
    property color critical: "#e06c75"

    property int radius: 5
    property int barHeight: 38

    // Wallpaper (saved to appearance.json and applied with awww)
    property string wallpaper: ""
    property string wallpaperFit: "crop"
    property bool wallpaperApplied: false
    readonly property string wallpaperDir: "/home/adam/pictures/wallpapers/"

    // Hyprland appearance (saved to appearance.json and ~/.config/hypr/hyprland.lua)
    property int gaps: 4
    property int gapsIn: 2
    property int borderSize: 2
    property int hyprRounding: 0
    property bool blur: false
    property bool shadow: false
    property bool animations: false
    property real inactiveOpacity: 1.0

    // Floating window title bars (hyprbars plugin, saved to hyprland.lua)
    property bool titleBars: true
    property int titleBarHeight: 28
    property bool titleBarShowTitle: true
    readonly property int barGap: 0
    readonly property int barBorderWidth: 1
    readonly property string fontFamily: "monospace"

    function currentPreset() {
        return root.presets[root.preset] || root.presets["default"]
    }

    function applyBaseColors() {
        const p = root.currentPreset()
        const c = root.lightMode ? p.light : p.dark
        root.bgBar = c.bgBar
        root.bgHover = c.bgHover
        root.bgPopup = c.bgPopup
        root.bgWindow = c.bgWindow
        root.borderOuter = c.borderOuter
        root.borderSubtle = c.borderSubtle
        root.textPrimary = c.textPrimary
        root.textSubtle = c.textSubtle
        root.textMuted = c.textMuted
        root.warn = c.warn
        root.critical = c.critical
    }

    function applyPreset(id) {
        if (!root.presets[id]) return
        root.preset = id
        const a = root.presets[id].accents
        root.accentTeal = a.teal
        root.accentCyan = a.cyan
        root.accentGlow = a.glow
        root.accentFoam = a.foam
        root.applyBaseColors()
        root.save()
    }

    function applyAccent(preset) {
        root.accentTeal = preset.teal
        root.accentCyan = preset.cyan
        root.accentGlow = preset.glow
        root.accentFoam = preset.foam
        root.save()
    }

    function applyMode(newMode) {
        root.mode = newMode
        root.applyBaseColors()
        root.save()
        root.runThemeScript()
    }

    function save() {
        root.saving = true
        store.mode = root.mode
        store.preset = root.preset
        store.accentTeal = String(root.accentTeal)
        store.accentCyan = String(root.accentCyan)
        store.accentGlow = String(root.accentGlow)
        store.accentFoam = String(root.accentFoam)
        store.radius = root.radius
        store.barHeight = root.barHeight
        store.gaps = root.gaps
        store.gapsIn = root.gapsIn
        store.borderSize = root.borderSize
        store.hyprRounding = root.hyprRounding
        store.blur = root.blur
        store.shadow = root.shadow
        store.animations = root.animations
        store.inactiveOpacity = root.inactiveOpacity
        store.titleBars = root.titleBars
        store.titleBarHeight = root.titleBarHeight
        store.titleBarShowTitle = root.titleBarShowTitle
        store.wallpaper = root.wallpaper
        store.wallpaperFit = root.wallpaperFit
        configFile.writeAdapter()
        root.saving = false
        hyprTimer.restart()
    }

    // Save the Hyprland block to hyprland.lua so it survives a reboot.
    property Timer hyprTimer: Timer {
        id: hyprTimer
        interval: 120
        repeat: false
        onTriggered: {
            if (hyprSave.running) {
                hyprTimer.restart()
                return
            }
            const data = {
                gaps: root.gaps,
                gapsIn: root.gapsIn,
                borderSize: root.borderSize,
                rounding: root.hyprRounding,
                blur: root.blur,
                shadow: root.shadow,
                animations: root.animations,
                inactiveOpacity: root.inactiveOpacity,
                activeBorder: [String(root.accentTeal), String(root.accentCyan)],
                titleBars: root.titleBars,
                titleBarHeight: root.titleBarHeight,
                titleBarShowTitle: root.titleBarShowTitle,
                barColor: String(root.bgBar),
                textSubtle: String(root.textSubtle),
                textPrimary: String(root.textPrimary),
                critical: String(root.critical),
                warn: String(root.warn),
                accentGlow: String(root.accentGlow),
                bgWindow: String(root.bgWindow)
            }
            hyprSave.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/save-hypr.py", JSON.stringify(data)]
            hyprSave.running = true
        }
    }

    property Process hyprSave: Process {
        id: hyprSave
    }

    property string syncedThemeMode: ""

    function runThemeScript() {
        root.themeSynced = true
        root.syncedThemeMode = root.mode
        if (themeScript.running) {
            themeSwitchTimer.restart()
            return
        }
        themeScript.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/theme-switch.py", root.mode]
        themeScript.running = true
    }

    property Timer themeSwitchTimer: Timer {
        id: themeSwitchTimer
        interval: 600
        repeat: false
        onTriggered: root.runThemeScript()
    }

    property Process themeScript: Process {
        id: themeScript
    }

    function syncFromStore() {
        if (root.saving) return
        if (store.mode) root.mode = store.mode
        if (store.preset && root.presets[store.preset]) root.preset = store.preset
        root.applyBaseColors()
        if (store.accentTeal) root.accentTeal = store.accentTeal
        if (store.accentCyan) root.accentCyan = store.accentCyan
        if (store.accentGlow) root.accentGlow = store.accentGlow
        if (store.accentFoam) root.accentFoam = store.accentFoam
        if (store.radius >= 0) root.radius = store.radius
        if (store.barHeight > 0) root.barHeight = store.barHeight
        root.gaps = store.gaps
        root.gapsIn = store.gapsIn
        root.borderSize = store.borderSize
        root.hyprRounding = store.hyprRounding
        root.blur = store.blur
        root.shadow = store.shadow
        root.animations = store.animations
        root.inactiveOpacity = store.inactiveOpacity
        if (typeof store.titleBars === "boolean") root.titleBars = store.titleBars
        if (store.titleBarHeight >= 12) root.titleBarHeight = store.titleBarHeight
        if (typeof store.titleBarShowTitle === "boolean") root.titleBarShowTitle = store.titleBarShowTitle
        if (typeof store.wallpaper === "string") root.wallpaper = store.wallpaper
        if (store.wallpaperFit === "crop" || store.wallpaperFit === "fit" || store.wallpaperFit === "stretch") root.wallpaperFit = store.wallpaperFit
        if (!root.wallpaperApplied && root.wallpaper.length > 0) {
            root.wallpaperApplied = true
            root.applyWallpaper(root.wallpaper)
        }
        if (root.mode !== root.syncedThemeMode) root.runThemeScript()
    }

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    function applyWallpaper(path) {
        const p = String(path || "")
        if (p.length === 0) return
        const fit = root.wallpaperFit || "crop"
        const cmd = "for i in $(seq 1 30); do awww img --resize " + fit + " " + root.shellQuote(p) + " >/dev/null 2>&1 && exit 0; sleep 0.4; done"
        wallpaperProc.command = ["sh", "-c", cmd]
        wallpaperProc.running = true
    }

    function setWallpaper(path) {
        const p = String(path || "")
        if (p.length === 0) return
        root.wallpaper = p
        root.wallpaperApplied = true
        root.applyWallpaper(p)
        root.save()
    }

    function setWallpaperFit(fit) {
        if (fit !== "crop" && fit !== "fit" && fit !== "stretch") return
        root.wallpaperFit = fit
        if (root.wallpaper.length > 0) root.applyWallpaper(root.wallpaper)
        root.save()
    }

    property Process wallpaperProc: Process {
        id: wallpaperProc
    }

    property FileView configFile: FileView {
        id: configView
        path: Quickshell.env("HOME") + "/.config/quickshell/appearance.json"
        watchChanges: false
        onLoaded: root.syncFromStore()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound)
                root.save()
        }

        adapter: JsonAdapter {
            id: store
            property string mode: "dark"
            property string preset: "default"
            property string accentTeal: "#326e5f"
            property string accentCyan: "#275d73"
            property string accentGlow: "#4fa894"
            property string accentFoam: "#7ab8c9"
            property int radius: 5
            property int barHeight: 38
            property int gaps: 4
            property int gapsIn: 2
            property int borderSize: 2
            property int hyprRounding: 0
            property bool blur: false
            property bool shadow: false
            property bool animations: false
            property real inactiveOpacity: 1.0
            property bool titleBars: true
            property int titleBarHeight: 28
            property bool titleBarShowTitle: true
            property string wallpaper: ""
            property string wallpaperFit: "crop"

            // Apply values as soon as the file is parsed.
            onModeChanged: root.syncFromStore()
            onPresetChanged: root.syncFromStore()
            onAccentTealChanged: root.syncFromStore()
            onAccentCyanChanged: root.syncFromStore()
            onAccentGlowChanged: root.syncFromStore()
            onAccentFoamChanged: root.syncFromStore()
            onRadiusChanged: root.syncFromStore()
            onBarHeightChanged: root.syncFromStore()
            onGapsChanged: root.syncFromStore()
            onGapsInChanged: root.syncFromStore()
            onBorderSizeChanged: root.syncFromStore()
            onHyprRoundingChanged: root.syncFromStore()
            onBlurChanged: root.syncFromStore()
            onShadowChanged: root.syncFromStore()
            onAnimationsChanged: root.syncFromStore()
            onInactiveOpacityChanged: root.syncFromStore()
            onTitleBarsChanged: root.syncFromStore()
            onTitleBarHeightChanged: root.syncFromStore()
            onTitleBarShowTitleChanged: root.syncFromStore()
            onWallpaperChanged: root.syncFromStore()
            onWallpaperFitChanged: root.syncFromStore()
        }
    }
}
