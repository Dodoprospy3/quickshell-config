{ config, lib, pkgs, ... }:

let
  # The live symlinks below point at this checkout, so the repository must stay
  # at ~/dotfiles. See README.md if you move it.
  repoDir = "${config.home.homeDirectory}/dotfiles";

  # Symlink a file or directory from this checkout into $HOME.
  #
  # mkOutOfStoreSymlink is used instead of copying into the Nix store so that
  # configs stay live/editable and applications that rewrite their own config
  # (quickshell, hyprland, the GTK theme switcher, nvim's lazy-lock.json, ...)
  # keep working. Versioning and rollback for these files comes from git; the
  # Nix flake pins everything else (packages, shell, tmux, plugins).
  live = path: config.lib.file.mkOutOfStoreSymlink "${repoDir}/${path}";
in
{
  home.username = "adam";
  home.homeDirectory = "/home/adam";
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  # ------------------------------------------------------------------- shell
  programs.zsh = {
    enable = true;
    dotDir = config.home.homeDirectory;

    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    historySubstringSearch.enable = true;

    oh-my-zsh = {
      enable = true;
      theme = "robbyrussell";
      plugins = [
        "git"
        "tmux-sessionizer"
      ];
      # tmux-sessionizer (and future custom plugins) live in the repo and are
      # linked to ~/.config/zsh/custom.
      custom = "${config.xdg.configHome}/zsh/custom";
    };

    shellAliases = {
      vim = "nvim";
      x = "tmux";
      z = "zoxide";
    };

    initContent = ''
      export EDITOR=nvim
      export SUDO_EDITOR=nvim
      export PATH="$HOME/.local/bin:$PATH"
    '';
  };

  programs.zoxide = {
    enable = true;
    options = [ "--cmd" "cd" ];
    enableZshIntegration = true;
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    # Single source of truth stays files/starship.toml; Nix converts it to the
    # generated config that Home Manager installs.
    settings = builtins.fromTOML (builtins.readFile ./files/starship.toml);
  };

  # --------------------------------------------------------------------- git
  programs.git = {
    enable = true;
    settings = {
      user.name = "Dodoprospy3";
      user.email = "dodoprospy3@gmail.com";
      init.defaultBranch = "main";
      core.editor = "nvim";
      safe.directory = [ "/etc/nixos" ];
    };
  };

  # -------------------------------------------------------------------- tmux
  programs.tmux = {
    enable = true;
    # tmux-sensible is loaded before our config so our settings win.
    sensibleOnTop = true;
    # Replaces TPM: the old config asked TPM to clone these at runtime.
    plugins = with pkgs.tmuxPlugins; [
      yank
      vim-tmux-navigator
    ];
    extraConfig = builtins.readFile ./files/tmux/tmux.conf;
  };

  # ---------------------------------------------------------------- dotfiles
  home.file = {
    # tmux reads the real config from ~/.config/tmux/tmux.conf.
    ".tmux.conf".text = ''
      source-file ~/.config/tmux/tmux.conf
    '';

    # Kept as generated text because it embeds the home directory.
    ".npmrc".text = ''
      prefix=${config.home.homeDirectory}/.local
    '';

    ".gtkrc-2.0".source = live "files/.gtkrc-2.0";
  };

  # Live-linked configs. Edit the matching file under ~/dotfiles/files/ and the
  # change is visible in ~/.config immediately.
  xdg.configFile = {
    "environment.d/90-quickshell-theme.conf".source = live "files/environment.d/90-quickshell-theme.conf";
    "ghostty/config.ghostty".source = live "files/ghostty/config.ghostty";
    "gtk-3.0".source = live "files/gtk-3.0";
    "gtk-4.0".source = live "files/gtk-4.0";
    "hypr".source = live "files/hypr";
    "mimeapps.list".source = live "files/mimeapps.list";
    "nvim".source = live "files/nvim";
    "opencode/cli.json".source = live "files/opencode/cli.json";
    "quickshell".source = live "files/quickshell";
    "rofi/config.rasi".source = live "files/rofi/config.rasi";
    "zed/settings.json".source = live "files/zed/settings.json";
    "zsh/custom".source = live "files/zsh/custom";
  };
}
