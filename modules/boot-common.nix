{ pkgs, lib, ... }:

{
  environment.systemPackages = [ pkgs.grub2 pkgs.efibootmgr ];

  boot.loader = {
    systemd-boot.enable = false;
    timeout = 3;

    grub = {
      enable = true;
      configurationLimit = 10;
      useOSProber = lib.mkDefault false;
      # The optional, machine-specific list is managed separately on /boot.
      extraEntries = lib.mkBefore ''
        # torii-boot-systems hook
        if [ -f "$prefix/torii-systems.cfg" ]; then
          source "$prefix/torii-systems.cfg"
        fi
      '';
    };
  };
}
