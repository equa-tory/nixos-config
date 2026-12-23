#!/bin/sh
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
zsh -ic 'ssh equa@192.168.1.50'
printf '\n[done, Enter to close] '
read _
