#!/usr/bin/env bash
set -euo pipefail
umask 077
# .NET's LocalApplicationData follows XDG_DATA_HOME; fix it even for menu launches.
export XDG_DATA_HOME="$HOME/.local/share"
export V2RAYN_LOCAL_APPLICATION_DATA_V2=1
data="$XDG_DATA_HOME/v2rayN"
mkdir -p "$data/bin/xray" "$data/bin/sing_box"
chmod 700 "$data"
exec 9>"$data/.nix-launch.lock"
flock 9
install_link() {
  local target="$1" path="$2" previous
  if [[ -L "$path" && "$(readlink "$path")" == "$target" ]]; then return; fi
  if [[ -e "$path" || -L "$path" ]]; then
    previous="$data/nix-previous"
    mkdir -p "$previous"
    # Never overwrite previous versions, including manually installed cores.
    previous=$(mktemp -d "$previous/$(basename "$path").XXXXXXXX")
    mv -- "$path" "$previous/"
  fi
  ln -s -- "$target" "$path"
}
install_link '@XRAY@' "$data/bin/xray/xray"
install_link '@SINGBOX@' "$data/bin/sing_box/sing-box-client"
install_link '@SINGBOX@' "$data/bin/sing_box/sing-box"
install_link '@GEOIP@' "$data/bin/geoip.dat"
install_link '@GEOSITE@' "$data/bin/geosite.dat"
flock -u 9
exec @V2RAYN@ "$@"
