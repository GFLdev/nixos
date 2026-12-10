# Windows owns nvme0n1p1-p4. p5 and p6 (FreeBSD's swap and UFS) are recreated by hand
# (README), and disko only wipes and formats those two partitions, never the whole disk.
{
  disko.devices.disk = {
    boot = {
      type = "disk";
      device = "/dev/nvme0n1p5";
      content = {
        type = "filesystem";
        format = "ext4";
        mountpoint = "/boot";
      };
    };
    root = {
      type = "disk";
      device = "/dev/nvme0n1p6";
      content = import ../../modules/luks-btrfs.nix;
    };
  };
}
