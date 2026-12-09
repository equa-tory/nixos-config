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
    PROTON_ENABLE_NVAPI = "1";
    PROTON_USE_NTSYNC = "1";
  };

  environment.systemPackages = with pkgs; [
    mangohud
    protonup-qt
    gamescope
  ];
}
