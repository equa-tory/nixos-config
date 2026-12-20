#!/usr/bin/env bash
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
source "$repo/packages/install-menu.sh"
tmpdir=$(mktemp -d)
trap 'rm -rf -- "$tmpdir"' EXIT
uefi=false
installer_disk_valid() { [[ $1 == /dev/vda ]]; }
lsblk() { echo 'vda /dev/vda 50G disk'; }
lspci() { :; }
mountpoint() { return 0; }
curl() { return 0; }
# Walk backwards through the wizard, retry invalid input and confirm manual mode.
installer_setup <<'INPUT' > "$tmpdir/back.log"
2

:back
1
john
:back
luz
:back
luz2
nixos
:back
nixos2
1
:back
1
2
d 2
/dev/vda
:back
/dev/vda
/dev/vda
INPUT
[[ $username == luz2 && $hostname == nixos2 && $gpu == 1 && $mode == 2 && $disk == /dev/vda ]]
[[ ${#nix_cache_options[@]} == 0 ]]
grep -q 'Invalid or empty address' "$tmpdir/back.log"
grep -q 'Enter a whole disk path' "$tmpdir/back.log"
# A custom cache is carried out of the function for Disko and nixos-install.
installer_setup <<'INPUT' > "$tmpdir/nexus.log"
2
http://192.168.1.50:8090
john

1
2
/dev/vda
/dev/vda
INPUT
[[ ${nix_cache_options[0]} == --option && ${nix_cache_options[1]} == substituters ]]
[[ ${nix_cache_options[2]} == 'http://192.168.1.50:8090/repository/nix-cache http://192.168.1.50:8090/repository/nix-hyprland' ]]
# Quitting is distinguished from a setup failure.
# EOF should stop rather than loop.
if installer_setup </dev/null > "$tmpdir/quit.log"; then exit 1; else rc=$?; fi
[[ $rc == 1 ]]
if installer_setup <<<' :quit' > "$tmpdir/quit.log"; then exit 1; else rc=$?; fi
[[ $rc == 2 ]]
echo 'Installer menu tests passed.'
