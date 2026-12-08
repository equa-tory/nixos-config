{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    v2rayn
    xray
    sing-box
  ];

  environment.sessionVariables = {
    XDG_DATA_HOME = "$HOME/.local/share";
  };
}
