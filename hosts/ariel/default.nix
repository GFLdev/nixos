# Home desktop: Xeon E5-2670 v3, RX 580, NVMe shared with Windows
{ pkgs, user, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
  ];

  # Windows' 100M ESP only fits GRUB itself; kernels live in /boot (disko.nix)
  fileSystems."/boot/efi" = {
    device = "/dev/nvme0n1p1";
    fsType = "vfat";
    options = [ "umask=0077" ];
  };
  boot.loader.efi.efiSysMountPoint = "/boot/efi";
  boot.loader.grub.useOSProber = true; # Windows on nvme0n1p3

  users.users.${user} = {
    isNormalUser = true;
    description = "Gabriel Franco Lourenço";
    extraGroups = [
      "wheel"
      "networkmanager"
      "docker"
    ];
    shell = pkgs.zsh;
  };

  # US international (dead keys for accents), as in hyprland.lua
  services.xserver.xkb = {
    layout = "us";
    variant = "intl";
  };
}
