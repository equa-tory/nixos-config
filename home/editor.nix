{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    neovim git gcc gnumake unzip nodejs ripgrep fd
    pyright omnisharp-roslyn clang-tools typescript-language-server
    vscode-langservers-extracted lua-language-server
    prettier jq libxml2
  ];

  # These point into the checkout so edits and lazy.nvim's lock updates are writable.
  xdg.configFile."kitty/kitty.conf".source =
    config.lib.file.mkOutOfStoreSymlink "/home/equa/nixos-config/home/kitty/kitty.conf";
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "/home/equa/nixos-config/home/nvim";
}
