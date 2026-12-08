# v2rayN on NixOS

`v2rayN` and the application-menu entry run the same Nix launcher. It fixes
`XDG_DATA_HOME` and forces v2rayN's local-data mode, so profiles and settings
live in `~/.local/share/v2rayN`. The Nix-store executable cannot write beside
itself, while a portable v2rayN in a writable directory uses that directory;
this explains the old `~/v2rayN` tree. Existing desktop autostart entries that
execute `v2rayN` also resolve to the launcher. Avoid launching a portable copy
or the store executable directly.

The active local-data tree and the older `~/v2rayN` tree are retained. Both
contained 16 profiles and 2 subscriptions when inspected, but equal counts do
not establish that their contents match. Nothing is merged or deleted; compare
and import any missing entries using v2rayN after making an encrypted backup.
The launcher restricts the active directory to the account owner. It links Xray,
sing-box, geoip.dat and geosite.dat from pinned Nix packages. Any conflicting
existing file is moved into a unique directory under
`~/.local/share/v2rayN/nix-previous`, never overwritten. The old `bin/srss`
files are retained for existing sing-box rules; they are user data and need a
backup. The in-app core and geo-data updater should not be used for Nix-managed
files; update them by deliberately changing the pinned Nix inputs instead.
Other core types and custom rule-set downloads are not installed by this module.

TUN is not required for the local HTTP proxy. On Linux, v2rayN 7.19.4 starts
its sing-box TUN core through `sudo -S`, prompting for the account's sudo
password when TUN is enabled. The module loads `tun` and keeps normal sudo
permissions; it does not add passwordless sudo or grant a file capability to a
user-writable binary. Test TUN in the GUI after switching, including routing,
DNS, and turning it off. This runs the core with root privileges while enabled.
Do not put the password into this repository.

`codex-proxy [arguments...]` starts Codex through the working local HTTP proxy
at `127.0.0.1:10808`, sets upper- and lower-case proxy variables, excludes
localhost from proxying, and uses `~/.codex/log`. Start/connect v2rayN first.

## Encrypted backup

Back up **both** trees before switching or importing profiles. Fully quit
v2rayN from its tray menu first, so SQLite and its journal are consistent.
This procedure includes GUI profiles, subscriptions, settings, generated/custom
core configs, and existing sing-box rule sets; it excludes replaceable binaries
and potentially sensitive logs. It produces encrypted data directly, without
creating a plaintext archive. Use a strong passphrase and keep a separate copy
of the archive and passphrase off this machine. Do not put either in Git.

In Bash:

```bash
set -euo pipefail
if pgrep -u "$(id -u)" -x v2rayN >/dev/null; then
  echo 'Quit v2rayN before backing up.' >&2; exit 1
fi
umask 077
export GPG_TTY="$(tty)"
mkdir -p "$HOME/Backups/v2rayN"
chmod 700 "$HOME/Backups/v2rayN"
backup_dir=$(mktemp -d "$HOME/Backups/v2rayN/backup-XXXXXXXX")
paths=()
for tree in .local/share/v2rayN v2rayN; do
  for part in guiConfigs binConfigs bin/srss; do
    [[ -d "$HOME/$tree/$part" ]] && paths+=("$tree/$part")
  done
done
((${#paths[@]})) || { echo 'No v2rayN data found.' >&2; exit 1; }
tar -C "$HOME" -czf - -- "${paths[@]}" |
  gpg --symmetric --cipher-algo AES256 --output "$backup_dir/profiles.tar.gz.gpg"
chmod 600 "$backup_dir/profiles.tar.gz.gpg"
printf 'Encrypted backup: %s\n' "$backup_dir/profiles.tar.gz.gpg"
```

Check that the archive can be decrypted before relying on it, for example
`gpg --decrypt "$backup_dir/profiles.tar.gz.gpg" | tar -tzf - >/dev/null`
(with `set -o pipefail`). This does not test the off-machine copy.

## Restore after reinstall

1. Install/switch this Nix configuration and **quit v2rayN**. Transfer the
   encrypted archive locally and select the intended backup. Only restore an
   archive you created or otherwise trust. Run the following in Bash; replace
   the example path with the archive's actual path:

```bash
set -euo pipefail
if pgrep -u "$(id -u)" -x v2rayN >/dev/null; then
  echo 'Quit v2rayN before restoring.' >&2; exit 1
fi
umask 077
export GPG_TTY="$(tty)"
archive="$HOME/Backups/v2rayN/CHOOSE-BACKUP/profiles.tar.gz.gpg"
staging=$(mktemp -d "${TMPDIR:-/tmp}/v2rayn-restore.XXXXXXXX")
chmod 700 "$staging"
gpg --decrypt "$archive" | tar -xzf - -C "$staging"
# Inspect the two trees in $staging privately before continuing.
```

2. Choose the active tree, `.local/share/v2rayN`, or the old `v2rayN` tree
   after inspecting the backup. The commands below restore the active tree;
   change `source_tree` if the old tree has the profiles you want. They retain
   any existing destination directory in a uniquely named private directory.

```bash
source_tree="$staging/.local/share/v2rayN"
target="$HOME/.local/share/v2rayN"
[[ -d "$source_tree/guiConfigs" ]] || { echo 'No GUI data in selected tree.' >&2; exit 1; }
mkdir -p "$target/bin"
chmod 700 "$target"
previous=$(mktemp -d "$target/restore-previous.XXXXXXXX")
for part in guiConfigs binConfigs bin/srss; do
  if [[ -d "$source_tree/$part" ]]; then
    if [[ -e "$target/$part" || -L "$target/$part" ]]; then
      mkdir -p "$previous/$(dirname "$part")"
      mv -- "$target/$part" "$previous/$part"
    fi
    mkdir -p "$(dirname "$target/$part")"
    cp -a -- "$source_tree/$part" "$target/$part"
  fi
done
printf 'Prior data retained at %s\n' "$previous"
printf 'Private plaintext staging directory to remove securely: %s\n' "$staging"
```

Remove the private staging directory when finished, using your normal method
for sensitive files. On copy-on-write filesystems deletion or overwriting does
not guarantee physical erasure; use encrypted storage for temporary files.
Launch v2rayN and verify profiles, subscriptions and the selected server before
removing any retained copies.

After reinstall, Nix restores the launcher, cores, geoip/geosite, desktop entry,
TUN module and `codex-proxy`. It cannot restore subscription URLs, passwords,
profile databases, GUI settings, custom configs or downloaded `.srs` files;
those require the encrypted backup. Credentials, subscription URLs, databases,
archives and decrypted staging files must stay outside the Git repository.
