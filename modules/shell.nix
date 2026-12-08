{ pkgs, ... }:

{
  programs.zsh.enable = true;
  users.users.equa.shell = pkgs.zsh;
}
