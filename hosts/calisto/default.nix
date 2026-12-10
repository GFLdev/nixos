# Office laptop: AMD, NVMe (whole disk)
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
  ];

  # Brazilian ABNT2, as in hyprland.lua
  services.xserver.xkb = {
    layout = "br";
    model = "abnt2";
  };
}
