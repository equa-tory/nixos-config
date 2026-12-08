{
  description = "Equa NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    helium.url = "github:oxcl/nix-flake-helium-browser";
    helium.inputs.nixpkgs.follows = "nixpkgs";

    codex-cli.url = "github:sadjow/codex-cli-nix";

    hyprland.url = "github:hyprwm/Hyprland/v0.57.2";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, helium, ... }@inputs: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };

      modules = [
        ./configuration.nix

        inputs.home-manager.nixosModules.home-manager

        {
          environment.systemPackages = [
            helium.packages.x86_64-linux.default
            inputs.codex-cli.packages.x86_64-linux.default
          ];

          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.users.equa = import ./home/home.nix;
        }
      ];
    };
  };
}
