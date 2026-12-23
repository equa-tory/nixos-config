{ inputs, pkgs, ... }:

let
  xray = inputs.nixpkgs-unstable.legacyPackages.x86_64-linux.xray;

  waybridge = pkgs.writeShellScriptBin "waybridge" ''
    export XRAY_BIN="${xray}/bin/xray"
    exec ${pkgs.python3}/bin/python3 \
      ${inputs.waybridge}/waybridge.py "$@"
  '';
in
{
  boot.kernelModules = [ "tun" ];
  environment.systemPackages = [ waybridge xray ];
}
