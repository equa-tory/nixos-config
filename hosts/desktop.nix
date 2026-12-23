{ username, ... }:

{
  imports = [
    ../hardware-configuration.nix
    ../modules/boot.nix
    ../modules/nvidia.nix
    ../modules/storage.nix
    ../modules/samba.nix
    ../modules/steam-prefixes.nix
  ];

  environment.sessionVariables.TORII_DESKTOP_PROFILE = "1";
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  users.users.${username}.extraGroups = [ "libvirtd" ];
}
