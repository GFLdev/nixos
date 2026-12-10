{
  description = "NixOS for ariel (home) and calisto (office)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Not following our nixpkgs: Hyprland's own pin is what hyprland.cachix.org has built
    hyprland.url = "github:hyprwm/Hyprland";
    # The tools share Hyprland's nixpkgs (one mesa/glibc), but keep their own hypr* library pins
    hyprlauncher = {
      url = "github:hyprwm/hyprlauncher";
      inputs.nixpkgs.follows = "hyprland/nixpkgs";
    };
    hyprpolkitagent = {
      url = "github:hyprwm/hyprpolkitagent";
      inputs.nixpkgs.follows = "hyprland/nixpkgs";
    };
    hyprlock = {
      url = "github:hyprwm/hyprlock";
      inputs.nixpkgs.follows = "hyprland/nixpkgs";
    };
    hypridle = {
      url = "github:hyprwm/hypridle";
      inputs.nixpkgs.follows = "hyprland/nixpkgs";
    };
    hyprpaper = {
      url = "github:hyprwm/hyprpaper";
      inputs.nixpkgs.follows = "hyprland/nixpkgs";
    };

    # Status bar libraries; same nixpkgs as the bar's python and gtk3
    astal = {
      url = "github:aylur/astal";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mono-icons = {
      url = "github:witalihirsch/Mono-icon-theme";
      flake = false;
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    let
      # user: who runs the desktop and gets home.nix
      host =
        name: user:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs user; };
          modules = [
            ./hosts/${name}
            ./modules/common.nix
            { networking.hostName = name; }
          ];
        };
    in
    {
      nixosConfigurations = {
        ariel = host "ariel" "gfl";
        calisto = host "calisto" "gabriel.franco"; # FreeIPA user, see hosts/calisto
      };
    };
}
