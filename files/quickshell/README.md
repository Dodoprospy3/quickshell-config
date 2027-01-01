# Functional Quickshell bar (NixOS + Hyprland)

This is a starting configuration for your existing `~/.config/quickshell/shell.qml`.

## What it includes

- Hyprland workspaces on the left.
- Clock centered in the bar.
- System tray, memory, CPU, network and battery on the right.
- Drag a right-side module onto another to reorder it.
- Press-and-hold a module to detach it into a floating panel.
- Close a floating panel with `×` to dock it again.
- Layout order, detached state and floating positions are written to
  `~/.config/quickshell/functional-shell.json`.

## Additional features

- Wallpapers can be picked in Settings > Wallpaper. The picker reads
  `/home/adam/pictures/wallpapers/` (a symlink to
  `/home/adam/pictures/walls/wallpapers`) and applies picks with
  `awww`. The current choice is saved in `appearance.json`.
- Hyprbars (loaded from the NixOS store) shows title bars only on floating
  windows. Tiled windows have no title bar.
- The bar has a weather module, a notification count from SwayNotificationCenter,
  a clipboard history, media details, a system monitor popup and more.
- The Settings window has Wi-Fi, Bluetooth, Notifications, Sound, Wallpaper,
  Windows, Appearance, Keybinds and System pages.

## Install

Back up your current config first:

```sh
cp -a ~/.config/quickshell ~/.config/quickshell.backup
```

Copy the contents of this directory into `~/.config/quickshell/`, preserving
the `modules/` and `components/` directories. Ensure `shell.qml` is at:

```text
~/.config/quickshell/shell.qml
```

Then run:

```sh
qs
```

If you run Quickshell with a different command/config selector, keep using your
existing launch command.

## NixOS packages

If these are not already installed, add them to your existing NixOS package
list (do not replace your current configuration):

```nix
environment.systemPackages = with pkgs; [
  quickshell
  upower
  networkmanager
];
```

`UPower` must be running for battery information. If NetworkManager is not
your network manager, replace the `nmcli` check in `modules/Network.qml` with
the command appropriate to your setup.

## Controls

- Click a workspace to switch to it.
- Drag a right-side module over another right-side module to reorder.
- Press and hold a right-side module to detach it.
- Drag a detached panel by its body to reposition it.
- Click `×` to dock a detached panel again.

## Important implementation notes

This is a functional first pass, not a finished polished shell. Detached panels use the same live data sources as the bar for tray, memory, CPU,
network and battery. The workspace list exposes workspaces 1–9; named/dynamic
workspace support can be added later. Hold a workspace or the clock to detach
those modules; hold a right-side module to detach it.

The CPU text parser assumes the English `top` output format. `free`, `top`,
and `nmcli` are invoked as separate process arguments through Quickshell's
Process API; no external scripts are installed.

Validate the QML against your installed Quickshell version before adding it to
a flake-managed immutable config. If the config is in a Git flake source,
remember to `git add` newly created files before rebuilding.
