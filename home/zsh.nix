{ config, pkgs, lib, ... }:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    history = {
      size = 100000;
      save = 100000;
      path = "${config.home.homeDirectory}/.zsh_history";
      share = true;
    };

    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];

    initContent = ''  
      source ~/.p10k.zsh
      source ~/.config/dotfiles/shellrc

      rebuild() {
        (
          cd ~/nixos-config &&
          git add flake.nix modules configuration.nix home &&
          sudo nixos-rebuild switch --flake .#nixos
        )
      }

      bindkey -e
      bindkey '^A' beginning-of-line
      bindkey '^E' end-of-line
      bindkey '^[[1;5D' backward-word
      bindkey '^[[1;5C' forward-word
      bindkey '^[[3~' delete-char
      bindkey '^[[H' beginning-of-line
      bindkey '^[[F' end-of-line

      bindkey '^[[3;5~' kill-word
    '';
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  home.file.".p10k.zsh".source = ./zsh/.p10k.zsh;

  xdg.configFile."dotfiles/shellrc".source = ./zsh/shellrc;
}
