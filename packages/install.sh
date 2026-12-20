#!/usr/bin/env bash
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Run as root"
mountpoint -q /iso || die "Boot from the NixOS installation ISO"

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"

echo "=== TORII INSTALLER ==="

uefi=false
[[ -d /sys/firmware/efi ]] && uefi=true
echo "UEFI: $uefi"

source "$repo/packages/install-ui.sh"
ui_init
source "$repo/packages/install-menu.sh"
if installer_setup; then
    :
else
    setup_status=$?
    [[ $setup_status == 2 ]] && exit 0
    die "Installation setup failed"
fi

mountpoint -q /mnt || die "Root is not mounted"

if [[ $uefi == true ]]; then
    [[ $(findmnt -rn -M /mnt/boot -o FSTYPE) == vfat ]] \
        || die "Mount the EFI partition at /mnt/boot"
fi

findmnt -R /mnt

gpu_import=""
case "$gpu" in
    1) ;;
    2) gpu_import="../modules/nvidia.nix" ;;
    *) die "Invalid GPU choice" ;;
esac

boot_import=""
boot_setting=""

if [[ $uefi == true ]]; then
    boot_import="../modules/boot-uefi.nix"
else
    boot_setting="boot.loader.grub.device = \"$disk\";"
fi

target="/mnt/home/$username/nixos-config"
[[ ! -e $target ]] || die "Configuration already exists"

mkdir -p "$(dirname "$target")"
git clone --no-hardlinks "$repo" "$target"
git -C "$target" remote set-url origin \
    https://github.com/equa-tory/nixos-config.git
git -C "$target" switch -c "machine-$hostname"

nixos-generate-config --root /mnt
cp /mnt/etc/nixos/hardware-configuration.nix \
    "$target/hosts/local-hardware.nix"

cat > "$target/hosts/local.nix" <<PROFILE
{
  username = "$username";

  module = {
    imports = [
      ./local-hardware.nix
      $boot_import
      $gpu_import
    ];

    networking.hostName = "$hostname";
    $boot_setting
  };
}
PROFILE

git -C "$target" add hosts/local.nix hosts/local-hardware.nix

# Temporary swap for machines with limited RAM.
ram=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
swap_total=$(awk '/^SwapTotal:/ {print $2}' /proc/meminfo)
swap=""
swap_active=0
jobs=2

cleanup() {
    if [[ -n $swap ]]; then
        if (( swap_active )); then
            swapoff "$swap" || return
        fi
        rm -f -- "$swap"
    fi
}

trap cleanup EXIT

if (( ram < 8000000 )); then
    jobs=1

    if (( swap_total < 4000000 )); then
        [[ $(df -PB1 /mnt | awk 'NR==2 {print $4}') -gt 34359738368 ]] \
            || die "Not enough free space for temporary swap"

        swap="/mnt/.torii-install-swap"
        [[ ! -e $swap ]] || die "Temporary swap already exists"

        case "$(findmnt -rn -M /mnt -o FSTYPE)" in
            ext4)
                install -m 600 /dev/null "$swap"
                fallocate -l 8G "$swap"
                mkswap "$swap"
                ;;
            btrfs)
                btrfs filesystem mkswapfile --size 8G "$swap"
                ;;
            *) die "Unsupported filesystem for temporary swap" ;;
        esac

        swapon "$swap"
        swap_active=1
    fi
fi

nixos-install --root /mnt \
    --flake "$target#nixos" \
    --option accept-flake-config false \
    "${nix_cache_options[@]}" \
    --max-jobs "$jobs" --cores 2

nixos-enter --root /mnt -c \
    "chown $username:users /home/$username &&
     chown -R $username:users /home/$username/nixos-config &&
     passwd $username"

echo "=== Installation complete ==="
echo "Remove the installation ISO and reboot."
