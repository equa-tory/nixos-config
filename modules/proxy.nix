{ pkgs, inputs, ... }:

let
  unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.system};
in
{
  environment.systemPackages = [
    unstable.v2rayn
    unstable.bashInteractive
    unstable.xray
    unstable.sing-box
  ];

  environment.sessionVariables = {
    XDG_DATA_HOME = "$HOME/.local/share";
  };
}
