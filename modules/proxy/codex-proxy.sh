#!/usr/bin/env bash
set -euo pipefail
umask 077
mkdir -p "$HOME/.codex/log"
proxy=http://127.0.0.1:10808
export HTTP_PROXY="$proxy" HTTPS_PROXY="$proxy" http_proxy="$proxy" https_proxy="$proxy"
export NO_PROXY=localhost,127.0.0.1 no_proxy=localhost,127.0.0.1
exec codex -c "log_dir=\"$HOME/.codex/log\"" "$@"
