{
  imports = [
    ./hardware-configuration.nix
    ./modules/boot.nix
    ./modules/nvidia.nix
    ./modules/audio.nix
    ./modules/desktop.nix
    ./modules/packages.nix
  ];

  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Moscow";

  users.users.equa = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "input" ];
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nixpkgs.config.allowUnfree = true;

  system.stateVersion = "26.05";
}
