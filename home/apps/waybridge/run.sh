#!/bin/sh
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
zsh -ic waybridge
printf '\n[done, Enter to close] '
read _
