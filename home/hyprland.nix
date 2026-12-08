{ config, pkgs, ... }:

{
  home.file."apps".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/apps";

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
    gtk3
    tesseract
    zbar
    libqalculate
    gdu
    eza
    zoxide
    htop
    yt-dlp
    mpv
    yazi
    tmux
    papirus-icon-theme
    sound-theme-freedesktop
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
