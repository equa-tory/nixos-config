{ config, pkgs, ... }:

{
  home.packages = with pkgs.kdePackages; [
    dolphin
    dolphin-plugins
    kio-extras
    ffmpegthumbs
    kdegraphics-thumbnailers
    kimageformats
    breeze
    breeze-icons
    ark
    qt6ct
    plasma-integration
    pkgs.darkly
    kservice
  ];

  xdg.configFile."dolphinrc".source =
    config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/nixos-config/home/dolphinrc";
}
