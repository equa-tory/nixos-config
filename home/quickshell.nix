{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    (quickshell.overrideAttrs (old: {
      buildInputs = (old.buildInputs or []) ++ [
        qt6.qtmultimedia
      ];
    }))
    playerctl
    bluez
    cava
    libqalculate
    libnotify
  ];

  xdg.configFile."quickshell".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/quickshell";
}
