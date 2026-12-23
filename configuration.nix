{ username, lib, ... }:

{
  imports = [
    ./modules/audio.nix
    ./modules/desktop.nix
    ./modules/boot-common.nix
    ./modules/graphics.nix
    ./modules/packages.nix
    ./modules/proxy.nix
    ./modules/shell.nix
    ./modules/bluetooth.nix
    ./modules/input.nix
    ./modules/helium.nix
    ./modules/gaming.nix
    ./modules/maintenance.nix
    ./modules/swap.nix
    ./modules/storage.nix
  ];

  networking.hostName = lib.mkDefault "nixos";
  networking.networkmanager.enable = true;
  services.speechd.enable = false;

  time.timeZone = "Europe/Moscow";

  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "input"
      "gamemode"
    ];
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nixpkgs.config.allowUnfree = true;

  services.openssh = {
    enable = true;
    openFirewall = true;
    settings.PermitRootLogin = "no";
  };

  nix.settings = {
    extra-substituters = [
      "https://hyprland.cachix.org"
    ];
    extra-trusted-public-keys = [
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    ];
  };

  nix.settings.auto-optimise-store = true;

  system.stateVersion = "26.05";
}
