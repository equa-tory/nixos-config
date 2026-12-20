{ config, pkgs, ... }:

let
  quickshellTorii = pkgs.symlinkJoin {
    name = "quickshell-torii";
    paths = [ pkgs.quickshell ];
    nativeBuildInputs = [ pkgs.makeWrapper ];

    postBuild = ''
      for bin in quickshell qs; do
        if [ -e "$out/bin/$bin" ]; then
          rm "$out/bin/$bin"
          makeWrapper "${pkgs.quickshell}/bin/$bin" "$out/bin/$bin" \
            --prefix NIXPKGS_QT6_QML_IMPORT_PATH : "${pkgs.qt6.qtmultimedia}/lib/qt-6/qml" \
            --prefix QT_PLUGIN_PATH : "${pkgs.qt6.qtmultimedia}/lib/qt-6/plugins"
        fi
      done
    '';
  };
in
{
  home.packages = with pkgs; [
    quickshellTorii
    playerctl
    bluez
    cava
    libqalculate
    libnotify
    chntpw
  ];

  xdg.configFile."quickshell".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/quickshell";
}
