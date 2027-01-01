# dotfiles

Reproducible user configuration for `adam` on NixOS, managed with
[Home Manager](https://github.com/nix-community/home-manager) and a Nix flake.

The repository lives at `~/dotfiles` (this path is assumed by the live links in
`home.nix`).

## Quick start

```sh
# Apply the configuration (first run on a fresh machine)
nix run github:nix-community/home-manager -- switch --flake ~/dotfiles#adam -b backup

# Normal rebuild after editing home.nix / flake.nix
home-manager switch --flake ~/dotfiles#adam -b backup

# Dry-run / build without activating
home-manager build --flake ~/dotfiles#adam

# Update pinned inputs (nixpkgs, home-manager) and apply
nix flake update --flake ~/dotfiles
home-manager switch --flake ~/dotfiles#adam -b backup

# Roll back
home-manager rollback
```

`-b backup` moves any pre-existing conflicting file to `<name>.backup` before
linking it. It is harmless to keep passing it.

## What is managed

| Area | Managed by | How to edit |
| --- | --- | --- |
| zsh, oh-my-zsh, plugins, aliases, PATH, editor | `home.nix` (`programs.zsh`) | edit `home.nix`, then switch |
| zoxide, starship | `home.nix` (`programs.zoxide`, `programs.starship`) | edit `home.nix` / `files/starship.toml`, then switch |
| git identity, editor, `safe.directory` | `home.nix` (`programs.git`) | edit `home.nix`, then switch |
| tmux + tmux-sensible/yank/vim-tmux-navigator | `home.nix` (`programs.tmux`) + `files/tmux/tmux.conf` | edit `files/tmux/tmux.conf`, then switch |
| hypr, quickshell, nvim, ghostty, rofi, zed, gtk, mimeapps, opencode UI, zsh custom plugins | Home Manager links into `files/` | edit files under `files/`; changes apply immediately |
| ghostty runtime theme, nvim `lazy-lock.json`, quickshell state, hypr `hyprland.lua`, GTK theme settings | the apps themselves | written through the live links back into `files/`; commit the changes |

System-level packages and services (Hyprland, Quickshell, Ghostty, rofi,
Neovim, Zed, fonts, display manager, etc.) still come from the NixOS
configuration in `/etc/nixos` / the `nix-config` repository. This repo makes the
user side reproducible.

### Why some files are live links

Configs under `files/` are symlinked via `mkOutOfStoreSymlink`, not copied into
the Nix store. Several of them are edited at runtime by your own tools:

- Quickshell writes `appearance.json` and `functional-shell.json`, runs
  `scripts/save-hypr.py` (rewrites `hypr/hyprland.lua`) and
  `scripts/theme-switch.py` (rewrites GTK `settings.ini` and the environment.d
  file).
- Neovim updates `lazy-lock.json` and `lua/config/themery-selected.lua`.
- Zed and Ghostty may rewrite their settings.

Store-managed read-only links would break those features. Nix still pins the
shell, shell plugins, tmux plugins, packages and flake inputs; Git versions the
live config files. **Commit runtime config changes from this repo.**

## Layout

```text
flake.nix        # pins nixpkgs + home-manager, exposes homeConfigurations.adam
flake.lock
home.nix         # packages/programs + mapping of files/ into $HOME
files/
  environment.d/ quickshell theme env
  ghostty/       config.ghostty
  gtk-3.0/       settings, colors, gtk.css
  gtk-4.0/       settings, colors, gtk.css
  hypr/          hyprland.lua, hyprlock.conf, monitor config
  nvim/          init.lua, lua/, lazy-lock.json (no screenshots/scratch files)
  opencode/      cli.json UI settings only
  quickshell/    QML shell, scripts, appearance + layout state
  rofi/          config.rasi
  tmux/          tmux.conf
  zed/           settings.json
  zsh/custom/    custom oh-my-zsh plugins (tmux-sessionizer)
  .gtkrc-2.0, mimeapps.list, starship.toml
```

### Optional: fold into the NixOS flake

The flake also exposes `homeModules.default`, so this can later be applied by
`nixos-rebuild` together with the system config. In `/etc/nixos/flake.nix`:

```nix
inputs = {
  # ...existing inputs...
  home-manager.url = "github:nix-community/home-manager";
  dotfiles = {
    url = "path:/home/adam/dotfiles"; # or your git URL once pushed
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.home-manager.follows = "home-manager";
  };
};

# In nixosConfigurations.nixos.modules, alongside ./configuration.nix:
#   home-manager.nixosModules.home-manager
#   {
#     home-manager.useGlobalPkgs = true;
#     home-manager.useUserPackages = true;
#     home-manager.backupFileExtension = "backup";
#     home-manager.users.adam = inputs.dotfiles.homeModules.default;
#   }
```

After that, `sudo nixos-rebuild switch --flake /etc/nixos#nixos` updates both
system and user config. Pick one approach or the other, not both at once: the
live links still point at `~/dotfiles`, so keep the clone there.

## Fresh machine checklist

1. Apply the NixOS configuration from the `nix-config` repository (system
   packages, desktop, fonts, etc.).
2. Clone this repo to `~/dotfiles` (add your remote first if it is not pushed
   yet).
3. Run the bootstrap switch command from "Quick start".
4. Log out/in (or start a new shell) so zsh, environment variables and desktop
   services pick up the new config.
5. Restore secrets separately — they are intentionally not in this repo.

## Not in this repo

- `~/.ssh` (private/public keys, `known_hosts`)
- `~/.config/opencode/service.json` (contains a local service password)
- Browser/app data (Chromium, Zen, Discord, Antigravity, etc.)
- Most KDE/XFCE app state generated by GUI tools
- System configuration in `/etc/nixos` (its own git repo)

Never commit tokens to `.npmrc` or other config files. `.gitignore` blocks the
obvious secret paths, but review `git diff` before committing.

## Notes on the migration

- The first switch backed up every replaced file/directory with a `.backup`
  suffix (e.g. `~/.zshrc.backup`, `~/.config/nvim.backup`). Once you have
  verified everything, those backups can be deleted.
- `~/.oh-my-zsh` is no longer used; Home Manager installs oh-my-zsh and its
  plugins from Nix instead. The old checkout can be removed after verifying
  zsh works.
- The old `~/.config/quickshell.backup` directory was preserved as
  `~/.config/quickshell.backup.2027-01-01`.
- Git config is generated at `~/.config/git/config`;
  the old `~/.gitconfig` was moved to `~/.gitconfig.backup`.
- Old per-app checkouts (`~/.config/nvim/.git`, `~/.config/hypr/.git`,
  `~/.config/quickshell/.git`, `~/.config/tmux/.git`) are inside the `.backup`
  directories or superseded; this repo is the single source of truth.
- Earlier experiments (`~/.config/home-manager/`, `/etc/nixos/home.nix`,
  `/etc/nixos/dotfiles/`) are not used by this configuration and can be cleaned
  up separately.
- tmux TPM is gone: plugins are now declared in `home.nix`. The old
  `~/.config/tmux/plugins` symlink (if present) is no longer needed.
- The rofi config previously hard-coded a `/nix/store/...` theme path; it now
  uses `@theme "transparent"` so it survives rofi updates.

## Add a remote and push

```sh
cd ~/dotfiles
git remote add origin git@github.com:Dodoprospy3/dotfiles.git   # or your preferred repo name
git push -u origin main
```
