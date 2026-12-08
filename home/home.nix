{ pkgs, ... }:

{
  imports = [
    ./zsh.nix
    ./kitty.nix
    ./nvim.nix
    ./hyprland.nix
    ./theme.nix
  ];

  home.username = "equa";
  home.homeDirectory = "/home/equa";
  home.stateVersion = "26.05";
}
