{ disk, uefi ? true, ... }:

{
  disko.devices.disk.main = {
    type = "disk";
    device = disk;

    content = {
      type = "gpt";

      partitions = (if uefi then {
        ESP = {
          size = "2G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
          };
        };
      } else {
        bios = {
          size = "1M";
          type = "EF02";
        };
      }) // {
        root = {
          size = "100%";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
}
