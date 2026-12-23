{ pkgs, ... }:

{
  home.packages = with pkgs; [
    ffmpeg
    fastfetch
    gdu
    eza
    zoxide
    htop
    yt-dlp
    mpv
    yazi
    tmux
    imv
    glow
    sqlitebrowser
    umu-launcher
    libarchive
    vdirsyncer
    khal
    discord

    (zathura.override {
      plugins = [ zathuraPkgs.zathura_pdf_mupdf ];
    })
  ];
}
