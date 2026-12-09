{ pkgs, ... }:

let
  steamAdd = pkgs.writeShellApplication {
    name = "torii-steam-add";

    runtimeInputs = with pkgs; [
      python3
      procps
    ];

    text = ''
      if [ "$#" -ne 1 ]; then
        echo "Usage: torii-steam-add /path/to/SteamLibrary"
        exit 1
      fi

      if pgrep -x steam >/dev/null; then
        echo "Close Steam first."
        exit 1
      fi

      python3 ${../packages/steam-add.py} "$1"
    '';
  };

  steamDefaults = pkgs.writeShellApplication {
    name = "torii-steam-defaults";

    runtimeInputs = with pkgs; [
      bash
      python3
      procps
    ];

    text = ''
      exec bash ${../packages/steam-defaults.sh} "$@"
    '';
  };
in
{
  home.packages = [
    steamAdd
    steamDefaults
  ];
}
