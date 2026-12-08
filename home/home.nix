{ pkgs, ... }:

{
  home.username = "equa";
  home.homeDirectory = "/home/equa";
  home.stateVersion = "26.05";

  imports = [ ./torii.nix ];
}
