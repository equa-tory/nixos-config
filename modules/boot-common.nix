{ pkgs, lib, ... }:

{
  environment.systemPackages = [ pkgs.grub2 ];

  boot.loader = {
    systemd-boot.enable = false;
    timeout = 3;

    grub = {
      enable = true;
      configurationLimit = 10;
      useOSProber = lib.mkDefault false;
    };
  };
}
