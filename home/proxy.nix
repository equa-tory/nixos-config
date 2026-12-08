{ pkgs, inputs, ... }:

let
  unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.system};
in
{
  xdg.dataFile."v2rayN/bin/sing_box/sing-box".source =
    "${unstable.sing-box}/bin/sing-box";
}
