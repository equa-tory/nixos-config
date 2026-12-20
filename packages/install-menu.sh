#!/usr/bin/env bash
# Collect all choices before any partition changes are made.

installer_disk_valid() {
    [[ -b $1 && $(lsblk -dnro TYPE "$1") == disk ]]
}

installer_setup() {
    local step=cache answer cache_choice=1 cache_server='' cache_nix cache_hypr cache
    local disk_input confirm partition_status
    username='' hostname='torii' disk='' gpu=1 mode=''
    # These settings are passed to both Disko and nixos-install, not saved on the target.
    INSTALL_NIX_CACHE_OPTIONS=()
    echo 'At any prompt before disk changes: :back returns to the previous step; :quit exits.'

    while :; do
        case "$step" in
            cache)
                echo; echo 'Package servers:'
                echo '  1. Public servers (recommended for other users)'
                echo '  2. Custom Nexus server (your local network)'
                read -rp 'Choice [1] (:back/:quit): ' answer || return 1
                case "$answer" in
                    :quit) echo 'Cancelled.'; return 2 ;;
                    :back) echo 'This is the first step.' ;;
                    ''|1) cache_choice=1; INSTALL_NIX_CACHE_OPTIONS=(); step=username ;;
                    2) cache_choice=2; step=server ;;
                    *) echo 'Enter 1 or 2.' ;;
                esac ;;
            server)
                echo 'Enter your server address, including http:// and the port.'
                read -rp "Nexus address (example: http://192.168.1.50:8090)${cache_server:+ [$cache_server]} (:back/:quit): " answer || return 1
                case "$answer" in :back) step=cache; continue ;; :quit) echo 'Cancelled.'; return 2 ;; esac
                answer=${answer:-$cache_server}
                [[ $answer =~ ^https?://[a-zA-Z0-9._:-]+/?$ ]] || { echo 'Invalid or empty address. Try again, or enter :back.'; continue; }
                cache_server=${answer%/}
                cache_nix="$cache_server/repository/nix-cache"
                cache_hypr="$cache_server/repository/nix-hyprland"
                for cache in "$cache_nix" "$cache_hypr"; do
                    if ! curl --fail --silent --show-error --max-time 10 "$cache/nix-cache-info" >/dev/null; then
                        echo "Cannot access $cache. Check the address and network, then try again."
                        continue 2
                    fi
                done
                INSTALL_NIX_CACHE_OPTIONS=(--option substituters "$cache_nix $cache_hypr" \
                    --option extra-trusted-public-keys 'hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=')
                step=username ;;
            username)
                echo; echo 'Enter the new account name (lowercase letters, digits, _ or -; start with a letter or _).'
                read -rp "Username${username:+ [$username]} (:back/:quit): " answer || return 1
                case "$answer" in
                    :back) if [[ $cache_choice == 2 ]]; then step=server; else step=cache; fi; continue ;;
                    :quit) echo 'Cancelled.'; return 2 ;;
                esac
                answer=${answer:-$username}
                [[ $answer =~ ^[a-z_][a-z0-9_-]{0,30}$ && $answer != root ]] || { echo 'Invalid username. Try again.'; continue; }
                username=$answer; step=hostname ;;
            hostname)
                echo; echo 'The hostname is the computer name on your network.'
                read -rp "Hostname [$hostname] (:back/:quit): " answer || return 1
                case "$answer" in :back) step=username; continue ;; :quit) echo 'Cancelled.'; return 2 ;; esac
                answer=${answer:-$hostname}
                [[ $answer =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*$ ]] || { echo 'Invalid hostname. Use letters, digits and hyphens.'; continue; }
                hostname=$answer; step=gpu ;;
            gpu)
                echo; echo 'Graphics (choose 1 for a virtual machine):'
                lspci | grep -Ei 'VGA|3D|Display' || true
                echo '  1. AMD / Intel / VM (Mesa)'
                echo '  2. NVIDIA (Turing or newer)'
                read -rp "Graphics [$gpu] (:back/:quit): " answer || return 1
                case "$answer" in :back) step=hostname; continue ;; :quit) echo 'Cancelled.'; return 2 ;; esac
                answer=${answer:-$gpu}
                case "$answer" in 1|2) gpu=$answer; step=mode ;; *) echo 'Enter 1 or 2.' ;; esac ;;
            mode)
                echo; echo 'Installation disk setup:'
                echo '  1. Erase an entire disk (all its partitions will be lost)'
                echo '  2. Use partitions you have already prepared and mounted at /mnt'
                echo '  3. Use free space on a GPT disk; optionally queue partitions for deletion'
                echo '     Existing partitions are never resized. At least 40 GiB for root is required.'
                read -rp 'Mode (:back/:quit): ' answer || return 1
                case "$answer" in
                    :back) step=gpu ;;
                    :quit) echo 'Cancelled.'; return 2 ;;
                    1|3) mode=$answer; step=disk ;;
                    2) mode=2; if [[ $uefi == true ]]; then step=manual; else step=disk; fi ;;
                    *) echo 'Enter 1, 2 or 3.' ;;
                esac ;;
            disk)
                echo; echo 'First choose a whole disk from the list (TYPE disk), for example /dev/vda.'
                if [[ $mode == 3 ]]; then
                    echo 'The next screen lets you select partitions to delete and a free region.'
                    echo 'Do not enter d 2 here: enter the disk path first.'
                fi
                lsblk -o NAME,PATH,SIZE,TYPE,FSTYPE,MODEL,MOUNTPOINTS
                read -rp "Disk path${disk:+ [$disk]} (:back/:quit): " disk_input || return 1
                case "$disk_input" in :back) step=mode; continue ;; :quit) echo 'Cancelled.'; return 2 ;; esac
                disk_input=${disk_input:-$disk}
                if [[ -z $disk_input ]] || ! disk_input=$(readlink -f -- "$disk_input") || ! installer_disk_valid "$disk_input"; then
                    echo 'Enter a whole disk path such as /dev/vda. Partition commands come on the next screen.'
                    continue
                fi
                disk=$disk_input
                case "$mode" in 1) step=erase ;; 2) step=manual ;; 3) step=free ;; esac ;;
            manual)
                if ! mountpoint -q /mnt || { [[ $uefi == true ]] && [[ $(findmnt -rn -M /mnt/boot -o FSTYPE) != vfat ]]; }; then
                    echo 'Mount your root partition at /mnt first; for UEFI also mount the EFI filesystem at /mnt/boot.'
                    read -rp 'Enter r to retry, :back to choose again, or :quit: ' answer || return 1
                    case "$answer" in :back) if [[ $uefi == true ]]; then step=mode; else step=disk; fi ;; :quit) echo 'Cancelled.'; return 2 ;; esac
                    continue
                fi
                if [[ $uefi == false ]]; then
                    echo "GRUB will be installed to $disk and may change its boot menu."
                    read -rp "Type $disk to confirm, or enter :back/:quit: " confirm || return 1
                    case "$confirm" in :back) step=disk; continue ;; :quit) echo 'Cancelled.'; return 2 ;; esac
                    [[ $confirm == "$disk" ]] || { echo 'Confirmation did not match; try again.'; continue; }
                fi
                break ;;
            erase)
                if mountpoint -q /mnt || lsblk -nr -o MOUNTPOINTS "$disk" | grep -q '[^[:space:]]'; then
                    echo 'The disk or /mnt has mounted filesystems. Unmount them or choose another disk.'
                    step=disk; continue
                fi
                echo "ALL DATA ON $disk WILL BE DELETED. Changes begin immediately after confirmation."
                read -rp "Type ERASE $disk to confirm, or enter :back/:quit: " confirm || return 1
                case "$confirm" in :back) step=disk; continue ;; :quit) echo 'Cancelled.'; return 2 ;; esac
                [[ $confirm == "ERASE $disk" ]] || { echo 'Confirmation did not match; try again.'; continue; }
                nix --extra-experimental-features 'nix-command flakes' \
                    --option accept-flake-config false "${INSTALL_NIX_CACHE_OPTIONS[@]}" run .#disko -- \
                    --mode destroy,format,mount --yes-wipe-all-disks \
                    --argstr disk "$disk" --arg uefi "$uefi" "$repo/packages/disko.nix" || return 1
                break ;;
            free)
                source "$repo/packages/partition-free.sh" || return 1
                PARTITION_APPLIED=0
                if partition_free_space "$disk" "$uefi"; then
                    break
                else
                    partition_status=$?
                    case "$partition_status" in
                        2) step=disk ;;
                        3) return 2 ;;
                        *)
                            if (( PARTITION_APPLIED )); then
                                echo 'Disk changes may have been applied. Inspect the disk before retrying.' >&2
                                return 1
                            fi
                            echo 'No disk changes were made. Choose another disk or go back.'
                            step=disk ;;
                    esac
                fi ;;
        esac
    done
    nix_cache_options=("${INSTALL_NIX_CACHE_OPTIONS[@]}")
}
