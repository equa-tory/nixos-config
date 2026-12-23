{ pkgs, ... }:

let
  smb = device: credentials: extraOptions: {
    inherit device;
    fsType = "cifs";
    options = [
      "credentials=/root/.smb-${credentials}"
      "_netdev"
      "nofail"
      "x-systemd.automount"
      "x-systemd.mount-timeout=10s"
      "uid=1000"
      "gid=1000"
      "file_mode=0664"
      "dir_mode=0775"
    ] ++ extraOptions;
  };
in
{
  environment.systemPackages = [ pkgs.cifs-utils ];

  fileSystems = {
    "/mnt/@" = smb "//192.168.1.50/@" "dorm" [];
    "/mnt/nas" = smb "//192.168.1.50/nas" "dorm" [];
    "/mnt/ssd" = smb "//192.168.1.50/ssd" "dorm" [];
    "/mnt/mass" = smb "//192.168.1.50/mass" "dorm" [];
    "/mnt/games" = smb "//192.168.1.50/mass/Games" "dorm" [
      "nobrl"
      "mfsymlinks"
      "file_mode=0775"
    ];
    "/mnt/media" = smb "//192.168.1.39/media" "media" [];
    "/mnt/umbrel" = smb "//192.168.1.23/equa's Umbrel" "umbrel" [
      "vers=3.0"
    ];
  };
}
