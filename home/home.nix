{ pkgs, ... }:

{
  imports = [
    ./zsh.nix
  ];

  home.username = "equa";
  home.homeDirectory = "/home/equa";
  home.stateVersion = "26.05";
}
