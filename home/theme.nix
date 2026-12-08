{ pkgs, ... }:

{
  home.packages = with pkgs; [
    adw-gtk3
    dconf
    gsettings-desktop-schemas
  ];

  dconf.enable = true;

  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    gtk-theme = "adw-gtk3-dark";
  };

  home.pointerCursor = {
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };
}
