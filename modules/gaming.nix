{ pkgs, ... }:

{
  programs.steam = {
    enable = true;
    gamescopeSession.enable = true;
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
  };

  programs.gamemode = {
    enable = true;
    enableRenice = true;

    settings.general = {
      desiredgov = "performance";
      softrealtime = "auto";
      renice = 10;
      ioprio = 0;
      inhibit_screensaver = 0;
    };
  };

  boot.kernelModules = [ "ntsync" ];

  environment.sessionVariables = {
    PROTON_USE_NTSYNC = "1";
    # Steam's overlay input does not work reliably with native Wayland SDL3 games.
    SDL_VIDEO_DRIVER = "x11";
  };

  environment.systemPackages = with pkgs; [
    mangohud
    protonup-qt
    gamescope
  ];
}
