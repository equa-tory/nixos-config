{ pkgs, inputs, ... }:

let
  drover = pkgs.stdenv.mkDerivation {
    pname = "discord-drover";
    version = "0.7";
    src = inputs.discord-drover;

    installPhase = ''
      mkdir -p $out/lib $out/share/discord-drover
      cp libdiscord_drover.so $out/lib/
      cp config.ini $out/share/discord-drover/
    '';
  };

  launcher = pkgs.writeShellScriptBin "discord-drover" ''
    for i in {1..60}; do
      if ${pkgs.netcat-openbsd}/bin/nc -z -w 1 127.0.0.1 10808; then
        break
      fi
      sleep 1
    done

    if ! ${pkgs.netcat-openbsd}/bin/nc -z -w 1 127.0.0.1 10808; then
      ${pkgs.libnotify}/bin/notify-send "Discord" "Waybridge proxy unavailable"
      exit 1
    fi

    export DDL_PROXY="socks5://127.0.0.1:10808"
    export DDL_PROXY_TCP=1
    export DDL_PROXY_UDP=1
    export DDL_FORCE_IPV4=1
    export DDL_CONFIG="${drover}/share/discord-drover/config.ini"
    export LD_PRELOAD="${drover}/lib/libdiscord_drover.so"

    exec ${pkgs.discord}/bin/discord \
      --disable-quic \
      --enable-features=WebRTCPipeWireCapturer \
      "$@"
  '';
in
{
  home.packages = [ launcher ];

  xdg.desktopEntries.discord = {
    name = "Discord";
    exec = "${launcher}/bin/discord-drover %U";
    icon = "discord";
    terminal = false;
    categories = [ "Network" "InstantMessaging" ];
  };
}
