{
  boot.loader.efi.canTouchEfiVariables = true;

  boot.loader.grub = {
    device = "nodev";
    efiSupport = true;
  };
}
