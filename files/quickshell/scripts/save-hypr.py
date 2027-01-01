#!/usr/bin/env python3
"""Write the quickshell appearance block into ~/.config/hypr/hyprland.lua."""
import json
import os
import sys

BEGIN = "-- BEGIN quickshell appearance (managed by Settings; edits here are overwritten)"
END = "-- END quickshell appearance"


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

    block = "\n".join([
        BEGIN,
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
        "})",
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
