{
  description = "Equa NixOS";
  
  nixConfig = {
    extra-substituters = [
      "https://hyprland.cachix.org"
    ];
    extra-trusted-public-keys = [
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    helium.url = "github:oxcl/nix-flake-helium-browser";
    helium.inputs.nixpkgs.follows = "nixpkgs";

    happ-nix.url = "github:d4hl/happ-nix";

    codex-cli.url = "github:sadjow/codex-cli-nix";

    hyprland.url = "github:hyprwm/Hyprland/v0.57.2";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins/2e03a09a92ba8b0adcd2840a69d84ffc2174b886";
      inputs.hyprland.follows = "hyprland";
    };

    discord-drover = {
      url = "github:tarantsevm/discord-drover-linux/af9b4d91ec52a793166a6515670c9be4e26ae37c";
      flake = false;
    };

    waybridge = {
      url = "github:equa-tory/waybridge";
      flake = false;
    };

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, helium, ... }@inputs:
    let
      local = if builtins.pathExists ./hosts/local.nix
        then import ./hosts/local.nix
        else null;

      mkSystem = host: username: nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs username; };

        modules = [
          ./configuration.nix
          host

          inputs.home-manager.nixosModules.home-manager

          {
            environment.systemPackages = [
              (helium.packages.x86_64-linux.default.override {
                flags = [
                  "--proxy-server=socks5://127.0.0.1:10808"
                  "--proxy-bypass-list=localhost;127.0.0.1;192.168.0.0/16;*.lan;<local>"
                ];
              })
              inputs.codex-cli.packages.x86_64-linux.default
            ];

            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs username; };
            home-manager.users.${username} = import ./home/home.nix;
          }
        ];
      };
    in
    {
      nixosConfigurations.nixos =
        if local == null
        then mkSystem ./hosts/desktop.nix "equa"
        else mkSystem local.module local.username;

      packages.x86_64-linux.disko =
        inputs.disko.packages.x86_64-linux.disko;
    };
}
