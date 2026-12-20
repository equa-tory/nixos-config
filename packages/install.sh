#!/usr/bin/env bash
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Run as root"
mountpoint -q /iso || die "Boot from the NixOS installation ISO"

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"

echo "=== TORII INSTALLER ==="

echo "1. Public package servers"
echo "2. Custom Nexus server"
read -rp "Package servers [1]: " cache_choice
cache_choice="${cache_choice:-1}"
nix_cache_options=()
case "$cache_choice" in
    1) ;;
    2)
        read -rp "Nexus address (e.g. http://192.168.1.50:8090): " cache_server
        [[ $cache_server =~ ^https?://[a-zA-Z0-9._:-]+/?$ ]] || die "Invalid server address"
        cache_server="${cache_server%/}"
        cache_nix="$cache_server/repository/nix-cache"
        cache_hypr="$cache_server/repository/nix-hyprland"
        for cache in "$cache_nix" "$cache_hypr"; do
            curl --fail --silent --show-error --max-time 10 "$cache/nix-cache-info" >/dev/null \
                || die "Cannot access Nix cache at $cache"
        done
        nix_cache_options=(--option substituters "$cache_nix $cache_hypr" \
            --option extra-trusted-public-keys 'hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=')
        ;;
    *) die "Invalid package server choice" ;;
esac

read -rp "Username: " username
[[ $username =~ ^[a-z_][a-z0-9_-]{0,30}$ && $username != root ]] \
    || die "Invalid username"

read -rp "Hostname [torii]: " hostname
hostname="${hostname:-torii}"
[[ $hostname =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*$ ]] \
    || die "Invalid hostname"

uefi=false
[[ -d /sys/firmware/efi ]] && uefi=true
echo "UEFI: $uefi"

echo "1. Erase disk and partition automatically"
echo "2. Use manually prepared partitions"
echo "3. Install into GPT free space"
read -rp "Mode: " mode

lsblk -o NAME,SIZE,TYPE,FSTYPE,MODEL,MOUNTPOINTS

disk=""
if [[ $mode == 1 || $mode == 3 || ( $mode == 2 && $uefi == false ) ]]; then
    read -rp "Boot disk (e.g. /dev/vda): " disk
    disk="$(readlink -f "$disk")"
    [[ -b $disk && $(lsblk -dnro TYPE "$disk") == disk ]] \
        || die "Invalid disk"
fi

if [[ $mode == 1 ]]; then
    mountpoint -q /mnt && die "/mnt is already mounted"

    if lsblk -nr -o MOUNTPOINTS "$disk" | grep -q '[^[:space:]]'; then
        die "Selected disk has mounted filesystems"
    fi

    echo "ALL DATA ON $disk WILL BE DELETED"
    read -rp "Type ERASE $disk to confirm: " confirm
    [[ $confirm == "ERASE $disk" ]] || die "Cancelled"

    nix --extra-experimental-features 'nix-command flakes' \
        --option accept-flake-config false "${nix_cache_options[@]}" run .#disko -- \
        --mode destroy,format,mount \
        --yes-wipe-all-disks \
        --argstr disk "$disk" \
        --arg uefi "$uefi" \
        "$repo/packages/disko.nix"

elif [[ $mode == 3 ]]; then
    source "$repo/packages/partition-free.sh"
    if partition_free_space "$disk" "$uefi"; then
        :
    else
        partition_status=$?
        [[ $partition_status == 2 ]] && exit 0
        die "Partition planning or preparation failed"
    fi

elif [[ $mode == 2 ]]; then
    mountpoint -q /mnt || die "Mount root at /mnt first"
    if [[ $uefi == false ]]; then
        read -rp "Install GRUB to $disk? Type $disk: " confirm
        [[ $confirm == "$disk" ]] || die "Cancelled"
    fi
else
    die "Invalid mode"
fi

mountpoint -q /mnt || die "Root is not mounted"

if [[ $uefi == true ]]; then
    [[ $(findmnt -rn -M /mnt/boot -o FSTYPE) == vfat ]] \
        || die "Mount the EFI partition at /mnt/boot"
fi

findmnt -R /mnt

echo "=== Graphics ==="
lspci | grep -Ei 'VGA|3D|Display' || true
echo "1. AMD / Intel / VM (Mesa)"
echo "2. NVIDIA (Turing or newer)"
read -rp "GPU [1]: " gpu
gpu="${gpu:-1}"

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
