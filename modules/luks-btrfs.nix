# disko content shared by both hosts: LUKS (password asked at boot) -> btrfs with an 8G swapfile
let
  opts = [
    "compress=zstd"
    "noatime"
  ];
in
{
  type = "luks";
  name = "crypted";
  settings.allowDiscards = true;
  content = {
    type = "btrfs";
    extraArgs = [ "-f" ];
    subvolumes = {
      "/root" = {
        mountpoint = "/";
        mountOptions = opts;
      };
      "/home" = {
        mountpoint = "/home";
        mountOptions = opts;
      };
      "/nix" = {
        mountpoint = "/nix";
        mountOptions = opts;
      };
      "/swap" = {
        mountpoint = "/.swapvol";
        swap.swapfile.size = "8G";
      };
    };
  };
}
