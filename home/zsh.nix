{ lib, pkgs, ... }:
{
  home.packages = with pkgs; [ eza fd fzf lsof ncurses ripgrep zoxide ];
  home.file.".zprofile".source = ./zsh/zprofile;
  # p10k configure rewrites this file, so seed it once rather than linking it to the store.
  home.activation.toriiP10k = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "$HOME/.p10k.zsh" ]; then
      run install -m 644 ${./zsh/p10k.zsh} "$HOME/.p10k.zsh"
    fi
  '';
  xdg.configFile."dotfiles/shellrc".source = ./zsh/shellrc;
  home.file.".zshrc".text = lib.replaceStrings
    [ "@P10K@" "@AUTOSUGGESTIONS@" "@SYNTAX_HIGHLIGHTING@" ]
    [ "${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme"
      "${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
      "${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]
    (builtins.readFile ./zsh/zshrc);
}
