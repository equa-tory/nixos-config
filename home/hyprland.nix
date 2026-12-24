{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    grim
    slurp
    cliphist
    wl-clipboard
    brightnessctl
    hyprpicker
    hyprsunset
    wayfreeze
    wf-recorder
    ydotool
    wtype
  ];

  xdg.configFile."hypr".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/hypr";
}
