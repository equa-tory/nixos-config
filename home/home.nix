{ pkgs, ... }:

{
  imports = [
    ./zsh.nix
    ./kitty.nix
    ./nvim.nix
    ./hyprland.nix
    ./theme.nix
    ./dolphin.nix
    ./mime.nix
    ./quickshell.nix
    ./torii.nix
    ./apps.nix
    ./steam-tools.nix
    ./discord.nix
  ];

  services.udiskie = {
    enable = true;
    automount = true;
    tray = "never";
  };

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };

  home.username = "equa";
  home.homeDirectory = "/home/equa";
  home.stateVersion = "26.05";
}
