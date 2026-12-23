{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    neovim
    ripgrep
    fd
    gcc
    gnumake
    unzip
    nodejs
    python3
    lua-language-server
    pyright
    typescript-language-server
    vscode-langservers-extracted
    clang-tools
    nil
    omnisharp-roslyn
    dotnet-sdk
    tree-sitter
  ];

  home.sessionVariables.EDITOR = "nvim";

  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/nvim";
}
