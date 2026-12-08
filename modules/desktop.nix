{ pkgs, inputs, config, ... }:

{
  programs.hyprland = {
    enable = true;
    package = inputs.hyprland.packages.x86_64-linux.hyprland;
    portalPackage = inputs.hyprland.packages.x86_64-linux.xdg-desktop-portal-hyprland;
  };


  services.greetd = {
    enable = true;
    settings = {
      initial_session = {
        command = "${config.programs.hyprland.package}/bin/Hyprland";
        user = "equa";
      };

      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --cmd ${config.programs.hyprland.package}/bin/Hyprland";
        user = "greeter";
      };
    };
  };
}
