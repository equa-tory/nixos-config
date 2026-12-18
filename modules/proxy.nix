{ inputs, pkgs, ... }:

let
  waybridge = pkgs.writeShellScriptBin "waybridge" ''
    export XRAY_BIN="${inputs.nixpkgs-unstable.legacyPackages.x86_64-linux.xray}/bin/xray"
    exec ${pkgs.python3}/bin/python3 \
      ${inputs.waybridge}/waybridge.py "$@"
  '';
in
{
  imports = [
    inputs.happ-nix.nixosModules.default
  ];

  programs.happ = {
    enable = true;
    tunMode.enable = true;
  };

  environment.systemPackages = [ waybridge ];
}
