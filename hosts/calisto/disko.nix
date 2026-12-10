# Wipes the whole NVMe: 1G ESP at /boot (GRUB and kernels), the rest LUKS -> btrfs
{
  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/nvme0n1";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        luks = {
          size = "100%";
          content = import ../../modules/luks-btrfs.nix;
        };
      };
    };
  };
}
