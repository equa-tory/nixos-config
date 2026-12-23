{
  username = "equa";

  module = {
    imports = [
      ./local-hardware.nix
      ../modules/boot-uefi.nix
      ../modules/nvidia.nix
    ];

    networking.hostName = "nixos";
    
  };
}
