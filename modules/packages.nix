{ config, lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    curl
    nano
    kitty
    gh
    openssh
    rsync
  ];
}

