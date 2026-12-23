{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.grub2 ];

  environment.shellAliases = {
    boot-windows = ''sudo grub-reboot "Windows" && sudo reboot'';
    boot-arch = ''sudo grub-reboot "Torii (Arch Linux)" && sudo reboot'';
  };

  boot.loader = {
    systemd-boot.enable = false;
    efi.canTouchEfiVariables = true;
    timeout = 3;

    grub = {
      enable = true;
      device = "nodev";
      efiSupport = true;
      configurationLimit = 10;
      useOSProber = false;

      extraEntries = ''
        if [ ! -f "$prefix/torii-systems.cfg" ]; then
          menuentry "Windows" {
            search --no-floppy --fs-uuid --set=root 755B-EFD2
            chainloader /EFI/Microsoft/Boot/bootmgfw.efi
          }

          menuentry "Torii (Arch Linux)" {
            search --no-floppy --fs-uuid --set=root C0CC-50B2
            chainloader /EFI/LIMINE/LIMINE_X64.EFI
          }
        fi
      '';
    };
  };
}
