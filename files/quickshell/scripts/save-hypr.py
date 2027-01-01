#!/usr/bin/env python3
"""Write the quickshell appearance block into ~/.config/hypr/hyprland.lua."""
import json
import os
import sys

BEGIN = "-- BEGIN quickshell appearance (managed by Settings; edits here are overwritten)"
END = "-- END quickshell appearance"
HYPRBARS_PATH = "/run/current-system/sw/lib/libhyprbars.so"


def num(value, default, low=None, high=None):
    try:
        v = float(value)
    except (TypeError, ValueError):
        return default
    if low is not None:
        v = max(low, v)
    if high is not None:
        v = min(high, v)
    return v


def fmt(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        if v.is_integer():
            return str(int(v))
        return ("%.2f" % v).rstrip("0").rstrip(".")
    return str(v)


def hypr_color(raw, fallback_hex="326e5f", alpha=None):
    """Convert #RRGGBB or #AARRGGBB to a Hyprland color string."""
    s = str(raw or "").strip().lstrip("#")
    if len(s) == 8:
        argb = s
        s = argb[2:]
        if alpha is None:
            alpha = argb[0:2]
    elif len(s) == 6:
        pass
    else:
        s = fallback_hex
    if alpha is not None and len(str(alpha)) == 8:
        pass
    if alpha is not None and len(str(alpha)) > 2:
        alpha = str(alpha)[-2:]
    if alpha is not None:
        return "rgba(%s%s)" % (s, str(alpha)[-2:])
    return "rgb(%s)" % s


def main():
    raw = sys.argv[1] if len(sys.argv) > 1 else "{}"
    data = json.loads(raw)

    teal = str(data.get("activeBorder", ["#326e5f", "#275d73"])[0])
    cyan = str(data.get("activeBorder", ["#326e5f", "#275d73"])[1])

    gaps = int(num(data.get("gaps"), 4, 0, 40))
    gaps_in = int(num(data.get("gapsIn"), 2, 0, 40))
    border = int(num(data.get("borderSize"), 2, 0, 10))
    rounding = int(num(data.get("rounding"), 0, 0, 24))
    opacity = num(data.get("inactiveOpacity"), 1.0, 0.3, 1.0)
    blur = bool(data.get("blur", False))
    shadow = bool(data.get("shadow", False))
    animations = bool(data.get("animations", False))

    title_bars = bool(data.get("titleBars", True))
    title_height = int(num(data.get("titleBarHeight"), 28, 12, 60))
    show_title = bool(data.get("titleBarShowTitle", True))
    text_size = max(8, min(20, int(round(title_height * 0.40))))

    bg_bar = hypr_color(data.get("barColor", "#e61f1f28"), "1f1f28")
    text_subtle = hypr_color(data.get("textSubtle", "#c8c093"), "c8c093")
    text_primary = hypr_color(data.get("textPrimary", "#dcd7ba"), "dcd7ba")
    accent_active = hypr_color(teal, "4d699b")
    close_bg = hypr_color(data.get("critical", "#e46876"), "e46876")
    close_fg = hypr_color(data.get("bgWindow", "#1f1f28"), "1f1f28")
    toggle_bg = hypr_color(data.get("warn", "#e6c384"), "e6c384")
    full_bg = hypr_color(data.get("accentGlow", "#7e9cd8"), "7e9cd8")

    block = "\n".join([
        BEGIN,
        "local qs_loaded_hyprbars = false",
        'for _, qs_plugin in pairs(hl.get_loaded_plugins and hl.get_loaded_plugins() or {}) do',
        '    if qs_plugin.name == "hyprbars" then qs_loaded_hyprbars = true end',
        "end",
        "if not qs_loaded_hyprbars and hl.plugin and hl.plugin.load then",
        '    hl.plugin.load("%s")' % HYPRBARS_PATH,
        "end",
        "hl.config({",
        "    general = {",
        "        gaps_in = %s," % gaps_in,
        "        gaps_out = %s," % gaps,
        "        border_size = %s," % border,
        "        col = {",
        '            active_border = { colors = {"%s", "%s"}, angle = 45 },' % (teal, cyan),
        "        },",
        "    },",
        "    decoration = {",
        "        rounding = %s," % rounding,
        "        inactive_opacity = %s," % fmt(opacity),
        "        shadow = { enabled = %s }," % fmt(shadow),
        "        blur = { enabled = %s }," % fmt(blur),
        "    },",
        "    animations = { enabled = %s }," % fmt(animations),
        "    plugin = {",
        "        hyprbars = {",
        "            enabled = %s," % fmt(title_bars),
        "            bar_height = %s," % title_height,
        "            bar_title_enabled = %s," % fmt(show_title),
        '            bar_text_font = "monospace",',
        "            bar_text_size = %s," % text_size,
        '            bar_text_align = "left",',
        "            bar_text_weight = 600,",
        "            bar_padding = 8,",
        "            bar_button_padding = 5,",
        "            bar_part_of_window = true,",
        "            bar_precedence_over_border = false,",
        "            bar_blur = false,",
        '            bar_color = "%s",' % bg_bar,
        '            col = { text = "%s" },' % text_primary,
        "        },",
        "    },",
        "})",
        "if hl.plugin and hl.plugin.hyprbars then",
        "    if hl.plugin.hyprbars.add_button then",
        '        hl.plugin.hyprbars.add_button({ bg_color = "%s", fg_color = "%s", size = 12, icon = "×", action = [[hyprctl dispatch \'hl.dsp.window.close()\']] })' % (close_bg, close_fg),
        '        hl.plugin.hyprbars.add_button({ bg_color = "%s", fg_color = "%s", size = 12, icon = "⇄", action = [[hyprctl dispatch \'hl.dsp.window.float({ action = "toggle" })\']] })' % (toggle_bg, close_fg),
        '        hl.plugin.hyprbars.add_button({ bg_color = "%s", fg_color = "%s", size = 12, icon = "⛶", action = [[hyprctl dispatch \'hl.dsp.window.fullscreen({ mode = "maximized" })\']] })' % (full_bg, close_fg),
        "    end",
        "end",
        'hl.window_rule({ name = "qs-no-titlebar-on-tiled", match = { float = false }, ["hyprbars:no_bar"] = true })',
        'hl.window_rule({ name = "qs-titlebar-focused", match = { float = true, focus = true }, ["hyprbars:bar_color"] = "%s", ["hyprbars:title_color"] = "%s" })' % (accent_active, text_primary),
        'hl.window_rule({ name = "qs-titlebar-unfocused", match = { float = true, focus = false }, ["hyprbars:bar_color"] = "%s", ["hyprbars:title_color"] = "%s" })' % (bg_bar, text_subtle),
        END,
    ])

    path = os.path.expanduser("~/.config/hypr/hyprland.lua")
    text = ""
    if os.path.exists(path):
        with open(path, "r", encoding="utf-8") as f:
            text = f.read()

    start = text.find(BEGIN)
    if start != -1:
        finish = text.find(END, start)
        if finish != -1:
            finish += len(END)
            tail = text[finish:]
            if tail.startswith("\n"):
                tail = tail[1:]
            text = text[:start] + block + ("\n" + tail if tail else "\n")
        else:
            text = text[:start] + block + "\n"
    else:
        if text and not text.endswith("\n"):
            text += "\n"
        text = text + ("\n" if text else "") + block + "\n"

    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


if __name__ == "__main__":
    main()
