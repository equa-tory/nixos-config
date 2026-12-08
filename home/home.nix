{ pkgs, ... }:

{
  imports = [
    ./zsh.nix
    ./kitty.nix
    ./nvim.nix
  ];

  home.username = "equa";
  home.homeDirectory = "/home/equa";
  home.stateVersion = "26.05";
}
