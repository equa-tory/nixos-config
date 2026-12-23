{ config, lib, pkgs, ... }:

{
  services.upower.enable = true;

  fonts.packages = with pkgs; [ 
    nerd-fonts.jetbrains-mono 
    noto-fonts-color-emoji  
    noto-fonts
    noto-fonts-cjk-sans
    font-awesome

   ];

  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    curl
    nano
    kitty
    gh
    codex
    openssh
    rsync
    python3
  ];
}
