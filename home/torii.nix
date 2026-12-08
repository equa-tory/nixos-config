{ config, lib, pkgs, ... }:
let
  toriiBin = pkgs.runCommand "torii-bin" {} ''
    cp -R ${./torii/bin} "$out"
    substituteInPlace "$out/torii-sound" --replace-fail "@SOUND_THEME@" "${pkgs.sound-theme-freedesktop}"
  '';
  shell = pkgs.symlinkJoin {
    name = "quickshell-torii";
    paths = [ pkgs.quickshell ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/quickshell \
        --prefix NIXPKGS_QT6_QML_IMPORT_PATH : "${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtQmlPrefix}" \
        --prefix QT_PLUGIN_PATH : "${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtPluginPrefix}"
      rm "$out/bin/qs"
      ln -s quickshell "$out/bin/qs"
    '';
  };
in {
  home.packages = with pkgs; [ shell python3 matugen ffmpeg wl-clipboard pulseaudio cliphist grim slurp wayfreeze jq libnotify procps pipewire ];
  xdg.configFile."quickshell/torii".source = ./quickshell/torii;
  xdg.configFile."torii/bin".source = toriiBin;
  xdg.configFile."torii/templates".source = ./torii/templates;
  home.activation.toriiSeed = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/Pictures/wallpapers" "$HOME/.config/torii"
    for image in ${./wallpapers}/*; do
      target="$HOME/Pictures/wallpapers/$(basename "$image")"
      if [ ! -e "$target" ]; then run install -m 644 "$image" "$target"; fi
    done
    if [ ! -e "$HOME/.config/torii/config.json" ]; then
      run install -m 644 ${pkgs.writeText "torii-config.json" "{}\n"} "$HOME/.config/torii/config.json"
    fi
    if [ ! -e "$HOME/.local/state/torii/theme/hypr.lua" ] || [ ! -e "$HOME/.local/state/torii/theme/tokens.json" ] || [ ! -e "$HOME/.local/state/torii/theme/kitty.conf" ] || [ ! -e "$HOME/.local/state/torii/theme/nvim.lua" ]; then
      run ${pkgs.coreutils}/bin/env PATH="${lib.makeBinPath [ pkgs.python3 pkgs.matugen pkgs.ffmpeg pkgs.coreutils ]}:$PATH" "$HOME/.config/torii/bin/torii-theme" restore
    fi
  '';
}
