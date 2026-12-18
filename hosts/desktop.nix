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

  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  users.users.${username}.extraGroups = [ "libvirtd" ];
}
