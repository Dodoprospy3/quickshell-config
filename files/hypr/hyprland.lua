local hl = hl

----------------
---- PLUGINS ---
----------------

-- mt 4 naw

------------------
---- MONITORS ----
------------------

hl.monitor({
    output   = "",
    mode     = "1920x1200@60",
    position = "auto",
    scale    = "1",
})


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "ghostty"
local fileManager = "dolphin"
local menu        = "rofi -show drun"


-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function () 
  hl.exec_cmd("qs")
  hl.exec_cmd("awww-daemon")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/configuring/core/environment-variables/

-- Hyprcursor (native Wayland / Hyprland apps)
hl.env("HYPRCURSOR_THEME", "Yaru")
hl.env("HYPRCURSOR_SIZE", "24")

-- XCursor fallback (XWayland, GTK, and older apps)
hl.env("XCURSOR_THEME", "Yaru")
hl.env("XCURSOR_SIZE", "24")


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in  = 4,
        gaps_out = 2,

        border_size = 2,

        col = {
            active_border   = { colors = {"#326e5f", "#275d73"}, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = true,

        -- Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 0,
        -- rounding_power = 1,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = false,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = false,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },

    animations = {
        enabled = false,
    },
})

hl.config({
    windowrule = {
        {
            name = "ghostty-blur",
            match = {
                class = "^(com\\.mitchellh\\.ghostty)$",
            },
            opacity = 0.85,
            blur = true,
        },
    },
})

-- Curves
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

-- Less bouncy spring (higher damping = less bounce)
hl.curve("easy", { type = "spring", mass = 1, stiffness = 770, dampening = 62 })

-- Animations
hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "easeOutQuint" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })

hl.animation({ leaf = "windows", enabled = true, speed = 4.5, spring = "easy" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, spring = "easy", style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.6, spring = "easy", style = "popin 85%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4.2, spring = "easy" })

hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })

hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })

-- Workspaces now slide (the good stuff)
hl.animation({ leaf = "workspaces", enabled = true, speed = 0.1, bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 0.1, bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 0.1, bezier = "easeOutQuint", style = "slide" })

hl.animation({ leaf = "zoomFactor", enabled = true, speed = 7, bezier = "quick" })
-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/configuring/layouts/dwindle-layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/configuring/layouts/master-layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/configuring/layouts/scrolling-layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = 1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = true, -- If true disables the random hyprland logo / anime girl background. :(
    },
})


----------------
---- LAYERS ----
----------------

hl.config({
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true, -- Set to false to make newly mapped top layers render below existing covering fullscreen window
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us,ara",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/configuring/core/devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

-- Applications
hl.bind("SUPER + RETURN", hl.dsp.exec_cmd(terminal))

hl.bind("SUPER  + SHIFT + RETURN", hl.dsp.exec_cmd("zen-beta"))


hl.bind("SUPER + CTRL + E", hl.dsp.exec_cmd("rofi -show emoji"))
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("rofi -show drun"))
-- hl.bind("SUPER + ALT + SPACE", hl.dsp.exec_cmd("wofi --show run"))
hl.bind("SUPER + E", hl.dsp.exec_cmd(fileManager))
hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd(fileManager))

-- Window management
hl.bind("SUPER + W", hl.dsp.window.close())

hl.bind("SUPER + F", hl.dsp.window.fullscreen())

hl.bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + P", hl.dsp.window.pseudo())
hl.bind("SUPER + J", hl.dsp.layout("togglesplit"))

-- Focus with arrows
hl.bind("SUPER + LEFT", hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + RIGHT", hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + UP", hl.dsp.focus({ direction = "up" }))
hl.bind("SUPER + DOWN", hl.dsp.focus({ direction = "down" }))

hl.bind("SUPER + CTRL + SPACE", hl.dsp.exec_cmd("waypaper"))

-- Move windows with Shift + arrows
hl.bind("SUPER + SHIFT + LEFT",
    hl.dsp.exec_cmd("hyprctl dispatch swapwindow l"))
hl.bind("SUPER + SHIFT + RIGHT",
    hl.dsp.exec_cmd("hyprctl dispatch swapwindow r"))
hl.bind("SUPER + SHIFT + UP",
    hl.dsp.exec_cmd("hyprctl dispatch swapwindow u"))
hl.bind("SUPER + SHIFT + DOWN",
    hl.dsp.exec_cmd("hyprctl dispatch swapwindow d"))

-- Workspaces 1-10
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key,
        hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key,
        hl.dsp.window.move({ workspace = i }))
end

-- Workspace navigation
hl.bind("SUPER + TAB",
    hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + SHIFT + TAB",
    hl.dsp.focus({ workspace = "e-1" }))

-- Scratchpad
hl.bind("SUPER + S",
    hl.dsp.workspace.toggle_special("magic"))

hl.bind("SUPER + ALT + S",
    hl.dsp.window.move({ workspace = "special:magic" }))

-- Clipboard history
hl.bind("SUPER + V",
    hl.dsp.exec_cmd("rofi -show run"))

-- Screenshots
hl.bind("PRINT",
    hl.dsp.exec_cmd("grim ~/Pictures/screenshot.png"))

-- hl.bind("SUPER + SHIFT + S",
--     hl.dsp.exec_cmd("grim -g \"$(slurp)\" ~/Pictures/screenshot.png"))

-- Lock screen (requires hyprlock)
hl.bind("SUPER + CTRL + L",
    hl.dsp.exec_cmd("hyprlock"))

-- Mouse window manipulation
hl.bind("SUPER + mouse:272",
    hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273",
    hl.dsp.window.resize(), { mouse = true })

-- Move windows with Super + Shift + arrows
hl.bind("SUPER + SHIFT + LEFT", hl.dsp.window.move({ direction = "left" }))
hl.bind("SUPER + SHIFT + RIGHT", hl.dsp.window.move({ direction = "right" }))
hl.bind("SUPER + SHIFT + UP", hl.dsp.window.move({ direction = "up" }))
hl.bind("SUPER + SHIFT + DOWN", hl.dsp.window.move({ direction = "down" }))

hl.bind("SUPER + COMMA", hl.dsp.exec_cmd("dunstctl close"))
hl.bind("SUPER + SHIFT + COMMA", hl.dsp.exec_cmd("dunstctl close-all"))

-- Window resizing
hl.bind("SUPER + Minus", hl.dsp.window.resize({
    x = -60, y = 0, relative = true
}))

hl.bind("SUPER + Equal", hl.dsp.window.resize({
    x = 60, y = 0, relative = true
}))

hl.bind("SUPER + SHIFT + Minus", hl.dsp.window.resize({
    x = 0, y = -60, relative = true
}))

hl.bind("SUPER + SHIFT + Equal", hl.dsp.window.resize({
    x = 0, y = 60, relative = true
}))


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- BEGIN quickshell appearance (managed by Settings; edits here are overwritten)
local qs_loaded_hyprbars = false
for _, qs_plugin in pairs(hl.get_loaded_plugins and hl.get_loaded_plugins() or {}) do
    if qs_plugin.name == "hyprbars" then qs_loaded_hyprbars = true end
end
if not qs_loaded_hyprbars and hl.plugin and hl.plugin.load then
    hl.plugin.load("/run/current-system/sw/lib/libhyprbars.so")
end
hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 6,
        border_size = 2,
        col = {
            active_border = { colors = {"#326e5f", "#275d73"}, angle = 45 },
        },
    },
    decoration = {
        rounding = 0,
        inactive_opacity = 0.9,
        shadow = { enabled = true },
        blur = { enabled = true },
    },
    animations = { enabled = true },
    plugin = {
        hyprbars = {
            enabled = true,
            bar_height = 28,
            bar_title_enabled = true,
            bar_text_font = "monospace",
            bar_text_size = 11,
            bar_text_align = "left",
            bar_text_weight = 600,
            bar_padding = 8,
            bar_button_padding = 5,
            bar_part_of_window = true,
            bar_precedence_over_border = false,
            bar_blur = false,
            bar_color = "rgba(1f1f28e6)",
            col = { text = "rgb(dcd7ba)" },
        },
    },
})
if hl.plugin and hl.plugin.hyprbars then
    if hl.plugin.hyprbars.add_button then
        hl.plugin.hyprbars.add_button({ bg_color = "rgb(e46876)", fg_color = "rgb(1f1f28)", size = 12, icon = "×", action = [[hyprctl dispatch 'hl.dsp.window.close()']] })
        hl.plugin.hyprbars.add_button({ bg_color = "rgb(e6c384)", fg_color = "rgb(1f1f28)", size = 12, icon = "⇄", action = [[hyprctl dispatch 'hl.dsp.window.float({ action = "toggle" })']] })
        hl.plugin.hyprbars.add_button({ bg_color = "rgb(d99a5b)", fg_color = "rgb(1f1f28)", size = 12, icon = "⛶", action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized" })']] })
    end
end
hl.window_rule({ name = "qs-no-titlebar-on-tiled", match = { float = false }, ["hyprbars:no_bar"] = true })
hl.window_rule({ name = "qs-titlebar-focused", match = { float = true, focus = true }, ["hyprbars:bar_color"] = "rgb(326e5f)", ["hyprbars:title_color"] = "rgb(dcd7ba)" })
hl.window_rule({ name = "qs-titlebar-unfocused", match = { float = true, focus = false }, ["hyprbars:bar_color"] = "rgba(1f1f28e6)", ["hyprbars:title_color"] = "rgb(c8c093)" })
-- END quickshell appearance
