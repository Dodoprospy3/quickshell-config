{
  description = "Adam's reproducible dotfiles (Home Manager + Nix flakes)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
    in
    {
      homeConfigurations.adam = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.${system};
        modules = [ ./home.nix ];
      };

      # Allows reusing this configuration from the NixOS flake:
      #   home-manager.users.adam = inputs.dotfiles.homeModules.default;
      homeModules.default = import ./home.nix;
    };
}
