# Shared by ariel and calisto
{
  inputs,
  pkgs,
  user,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;

  # Status bar icons (astal/bar.py)
  phosphor = pkgs.runCommand "phosphor-font" { } ''
    install -Dm644 ${
      pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/phosphor-icons/web/v2.1.2/src/regular/Phosphor.ttf";
        hash = "sha256-BrkeAit+6JmmPvzth5OSp08LrL2lTkRn6fZjIg0XOhA=";
      }
    } $out/share/fonts/truetype/Phosphor.ttf
  '';
in
{
  imports = [
    inputs.disko.nixosModules.disko
    inputs.home-manager.nixosModules.home-manager
  ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    substituters = [ "https://hyprland.cachix.org" ];
    trusted-public-keys = [ "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=" ];
  };
  nixpkgs.config.allowUnfree = true;

  # GRUB on UEFI. /boot is unencrypted, the initrd unlocks LUKS (see disko.nix)
  boot.loader = {
    efi.canTouchEfiVariables = true;
    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
    };
  };

  networking.networkmanager.enable = true;
  services.netbird.enable = true;
  hardware.bluetooth.enable = true; # bluetui (home.nix)

  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "pt_BR.UTF-8";
  console.useXkbConfig = true; # TTY follows each host's services.xserver.xkb

  # ~/.zshrc (shell repo) runs compinit and sets the rest
  programs.zsh = {
    enable = true;
    enableGlobalCompInit = false;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
  };

  # Hyprland from its flake, started with `uwsm start hyprland-uwsm.desktop` (zshrc: hypr)
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    package = inputs.hyprland.packages.${system}.hyprland;
    portalPackage = inputs.hyprland.packages.${system}.xdg-desktop-portal-hyprland;
  };
  # Hyprland's flake is built against unstable mesa; stable's mesa with it lags (Hyprland wiki, #5148)
  hardware.graphics.package = inputs.hyprland.inputs.nixpkgs.legacyPackages.${system}.mesa;
  security.polkit.enable = true; # hyprpolkitagent (home.nix) asks for the password
  security.pam.services.hyprlock = { }; # without it, hyprlock can't unlock
  programs.dconf.enable = true; # GTK settings from home.nix

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true; # JACK apps go through `pw-jack` (home.nix)
  };

  virtualisation.docker.enable = true;
  virtualisation.libvirtd.enable = true; # QEMU/KVM, driven by virt-manager (home.nix)
  users.groups.libvirtd.members = [ user ];
  programs.nix-ld.enable = true; # uv's standalone Pythons
  programs.nh = {
    enable = true;
    flake = "/home/${user}/Repos/nixos";
    clean.enable = true;
  };

  fonts.packages = with pkgs; [
    nerd-fonts.iosevka
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    phosphor
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs; };
    users.${user} = ../home.nix;
  };

  system.stateVersion = "26.11";
}
