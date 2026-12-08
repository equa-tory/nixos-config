{
  boot.supportedFilesystems = [ "ntfs3" ];

  fileSystems = {
    "/mnt/ssd02" = {
      device = "/dev/disk/by-uuid/1C1A6F1C1A6EF266";
      fsType = "ntfs3";
      options = [
        "uid=1000" "gid=1000" "umask=022"
        "nofail" "x-systemd.automount"
        "x-systemd.device-timeout=2s"
      ];
    };

    "/mnt/hdd01" = {
      device = "/dev/disk/by-uuid/3A6C2C426C2BF773";
      fsType = "ntfs3";
      options = [
        "uid=1000" "gid=1000" "umask=022"
        "nofail" "x-systemd.automount"
        "x-systemd.device-timeout=2s"
      ];
    };

    "/mnt/hdd02" = {
      device = "/dev/disk/by-uuid/9EBE50C6BE50991B";
      fsType = "ntfs3";
      options = [
        "uid=1000" "gid=1000" "umask=022"
        "nofail" "x-systemd.automount"
        "x-systemd.device-timeout=2s"
      ];
    };
  };
}
