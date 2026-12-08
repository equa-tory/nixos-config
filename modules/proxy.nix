{ pkgs, ... }:
let
  v2rayLauncher = pkgs.writeShellApplication {
    name = "v2rayN";
    runtimeInputs = with pkgs; [ coreutils util-linux ];
    text = builtins.replaceStrings
      [ "@XRAY@" "@SINGBOX@" "@GEOIP@" "@GEOSITE@" "@V2RAYN@" ]
      [ "${pkgs.xray}/bin/xray" "${pkgs.sing-box}/bin/sing-box"
        "${pkgs.v2ray-geoip}/share/v2ray/geoip.dat"
        "${pkgs.v2ray-domain-list-community}/share/v2ray/geosite.dat"
        "${pkgs.v2rayn}/bin/v2rayN" ]
      (builtins.readFile ./proxy/launcher.sh);
  };
  codexProxy = pkgs.writeShellApplication {
    name = "codex-proxy";
    text = builtins.readFile ./proxy/codex-proxy.sh;
  };
  desktop = pkgs.makeDesktopItem {
    name = "v2rayn";
    desktopName = "v2rayN";
    genericName = "v2rayN";
    comment = "Proxy client";
    icon = "v2rayn";
    exec = "${v2rayLauncher}/bin/v2rayN";
    categories = [ "Network" ];
  };
in {
  boot.kernelModules = [ "tun" ];
  # v2rayN invokes sudo for its sing-box TUN core; wheel authentication is required.
  security.sudo.enable = true;
  # Keep the application icon without exposing the unwrapped desktop entry or launcher.
  environment.pathsToLink = [ "/share/icons" ];
  environment.systemPackages = [ v2rayLauncher desktop codexProxy pkgs.xray pkgs.sing-box pkgs.gnupg pkgs.pinentry-curses (pkgs.runCommand "v2rayn-icons" {} ''
    mkdir -p "$out/share"
    ln -s ${pkgs.v2rayn}/share/icons "$out/share/icons"
  '') ];
}
