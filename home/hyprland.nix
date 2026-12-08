{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    brightnessctl
    playerctl
    xdg-utils
  ];

  xdg.configFile."hypr/hyprland.lua".source =
    config.lib.file.mkOutOfStoreSymlink
      "/home/equa/nixos-config/home/hyprland/hyprland.lua";

  xdg.configFile."hypr/modules".source =
    config.lib.file.mkOutOfStoreSymlink
      "/home/equa/nixos-config/home/hyprland/modules";

  xdg.configFile."hypr/fallback.lua".source =
    ./hyprland/fallback.lua;
}
