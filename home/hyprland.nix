{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    (quickshell.overrideAttrs (old: {
      buildInputs = (old.buildInputs or []) ++ [
        qt6.qtmultimedia
      ];
    }))
    jq
    python3
    imagemagick
    matugen
    playerctl
    grim
    slurp
    cliphist
    wl-clipboard
    brightnessctl
    hyprpicker
    hyprsunset
    libnotify
    ffmpeg
    fastfetch
    bluez
    cava
    wf-recorder
    ydotool
    wtype
    gnome-keyring
  ];

  xdg.configFile."hypr".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/hypr";

  xdg.configFile."quickshell".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/quickshell";

  xdg.configFile."torii".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/torii";
}
