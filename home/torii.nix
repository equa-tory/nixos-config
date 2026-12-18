{ config, pkgs, inputs, ... }:

{
  home.packages = with pkgs; [
    inputs.nixpkgs-unstable.legacyPackages.x86_64-linux.matugen

    (writeShellScriptBin "helium-browser" ''
      exec helium "$@"
    '')

    jq
    python3
    imagemagick
    gnome-keyring
    gtk3
    (tesseract.override { enableLanguages = [ "eng" "rus" "osd" ]; })
    zbar
    papirus-icon-theme
    sound-theme-freedesktop
    glib.bin
    file
  ];

  home.file."apps".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/apps";

  home.activation.seedWallpapers =
    config.lib.dag.entryAfter [ "writeBoundary" ] ''
      mkdir -p "$HOME/Pictures/wallpapers"
      cp -n ${./wallpapers}/* "$HOME/Pictures/wallpapers/"
      chmod u+w "$HOME/Pictures/wallpapers/"*
    '';

  xdg.configFile."torii".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/torii";
}
