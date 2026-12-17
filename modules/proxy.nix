{ inputs, pkgs, ... }:

let
  waybridge = pkgs.writeShellScriptBin "waybridge" ''
    export XRAY_BIN="${pkgs.xray}/bin/xray"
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
