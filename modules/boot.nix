{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.grub2 ];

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
        menuentry "Windows" {
          search --no-floppy --fs-uuid --set=root 755B-EFD2
          chainloader /EFI/Microsoft/Boot/bootmgfw.efi
        }

        menuentry "Torii (Arch Linux)" {
          search --no-floppy --fs-uuid --set=root C0CC-50B2
          chainloader /EFI/LIMINE/LIMINE_X64.EFI
        }
      '';
    };
  };
}
