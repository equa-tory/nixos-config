{ config, lib, ... }:

let
  mimeTypes = lib.filter (s: s != "")
    (lib.splitString "\n"
      (builtins.readFile ./torii-mime-types.txt));
in
{
  xdg.desktopEntries.torii-open = {
    name = "Open (torii)";
    exec = "${config.home.homeDirectory}/.config/torii/bin/torii-open %F";
    icon = "document-open";
    terminal = false;
    noDisplay = false;
    mimeType = mimeTypes;
  };

  xdg.mimeApps = {
    enable = true;

    defaultApplications =
      (lib.genAttrs mimeTypes (_: "torii-open.desktop"))
      // {
        "inode/directory" = "org.kde.dolphin.desktop";
        "text/html" = "helium.desktop";
        "x-scheme-handler/http" = "helium.desktop";
        "x-scheme-handler/https" = "helium.desktop";
      };
  };
}
