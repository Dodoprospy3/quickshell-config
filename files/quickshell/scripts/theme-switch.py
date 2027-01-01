#!/usr/bin/env python3
import os, sys, subprocess

mode = sys.argv[1] if len(sys.argv) > 1 else "dark"
home = os.environ.get("HOME", "")
if not home:
    print("HOME not set")
    sys.exit(1)

# GTK 3/4 settings.ini
for gtk_dir in [os.path.join(home, ".config", "gtk-3.0"), os.path.join(home, ".config", "gtk-4.0")]:
    ini = os.path.join(gtk_dir, "settings.ini")
    if not os.path.isdir(gtk_dir):
        continue
    dark_theme = "Yaru-dark"
    light_theme = "Yaru"
    theme_name = dark_theme if mode == "dark" else light_theme
    prefer_dark = "true" if mode == "dark" else "false"
    content = (
        "[Settings]\n"
        f"gtk-application-prefer-dark-theme={prefer_dark}\n"
        f"gtk-theme-name={theme_name}\n"
        "gtk-icon-theme-name=breeze-dark\n"
        "gtk-font-name=Noto Sans,  10\n"
        "gtk-cursor-theme-name=volantes_cursors\n"
        "gtk-cursor-theme-size=32\n"
        "gtk-menu-images=true\n"
        "gtk-button-images=true\n"
        "gtk-sound-theme-name=ocean\n"
        "gtk-primary-button-warps-slider=true\n"
        "gtk-enable-animations=true\n"
    )
    with open(ini, "w") as f:
        f.write(content)

# GTK2 (just in case)
gtk2_rc = os.path.join(home, ".gtkrc-2.0")
if os.path.exists(gtk2_rc):
    # GTK2 does not support the same keys; leave as-is.
    pass

# dcolor-scheme
try:
    scheme = "prefer-dark" if mode == "dark" else "default"
    subprocess.run(
        ["dconf", "write", "/org/gnome/desktop/interface/color-scheme", f"'{scheme}'"],
        check=False,
    )
except Exception:
    pass

# KDE globals (simple comment, actual color scheme switching would need more logic)
kde_file = os.path.join(home, ".config", "kdeglobals")
if os.path.exists(kde_file):
    pass

# Write Qt env for new sessions
env_dir = os.path.join(home, ".config", "environment.d")
os.makedirs(env_dir, exist_ok=True)
env_file = os.path.join(env_dir, "90-quickshell-theme.conf")
with open(env_file, "w") as f:
    f.write("# Qt platform theme integration\n")
    f.write(f"QT_QPA_PLATFORMTHEME=kde\n")
    # QT_PLUGIN_PATH can be set if needed

print(f"Theme switched to {mode}")