{
  username = "alex";

  module = {
    imports = [
      ./local-hardware.nix
      ../modules/boot-uefi.nix
    ];

    networking.hostName = "torii";
  };
}
