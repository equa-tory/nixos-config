#!/usr/bin/env bash
# GPT planning and installation into one contiguous free region.
# Sourced by install.sh; planning functions are also usable with disk images.

partition_read_table() {
    local device=$1 dump line node suffix start size
    PART_START=() PART_SIZE=() PART_NODE=()
    dump=$(sfdisk --dump "$device") || return 1
    PART_DUMP=$dump
    [[ $dump == *$'label: gpt\n'* ]] || { echo 'Only GPT partition tables are supported.' >&2; return 1; }
    PART_FIRST=$(awk '/^first-lba:/ {print $2}' <<< "$dump")
    PART_LAST=$(awk '/^last-lba:/ {print $2}' <<< "$dump")
    PART_SECTOR=$(awk '/^sector-size:/ {print $2}' <<< "$dump")
    [[ $PART_FIRST =~ ^[0-9]+$ && $PART_LAST =~ ^[0-9]+$ && $PART_SECTOR =~ ^(512|4096)$ ]] || {
        echo 'Unsupported GPT geometry.' >&2; return 1;
    }
    while IFS= read -r line; do
        [[ $line == "$device"*' : '* ]] || continue
        node=${line%% : *}; suffix=${node#"$device"}; suffix=${suffix#p}
        [[ $suffix =~ ^[1-9][0-9]*$ ]] || { echo 'Unsupported partition name.' >&2; return 1; }
        [[ $line =~ start=[[:space:]]*([0-9]+) ]] || return 1; start=${BASH_REMATCH[1]}
        [[ $line =~ size=[[:space:]]*([0-9]+) ]] || return 1; size=${BASH_REMATCH[1]}
        (( size > 0 && start >= PART_FIRST && start + size - 1 <= PART_LAST )) || return 1
        PART_NODE[$suffix]=$node; PART_START[$suffix]=$start; PART_SIZE[$suffix]=$size
    done <<< "$dump"
}

# Compute aligned gaps after ignoring the partition numbers in DELETE_PARTS.
partition_find_gaps() {
    local n start end current aligned align previous=0
    local -a entries=()
    GAP_START=() GAP_END=()
    align=$((1048576 / PART_SECTOR)); current=$PART_FIRST
    for n in "${!PART_START[@]}"; do
        [[ ${DELETE_PARTS[$n]:-0} == 1 ]] && continue
        entries+=("${PART_START[$n]} $((PART_START[$n] + PART_SIZE[$n] - 1))")
    done
    if ((${#entries[@]})); then
        while read -r start end; do
            [[ $start =~ ^[0-9]+$ && $end =~ ^[0-9]+$ ]] || return 1
            (( start > previous )) || { echo 'Overlapping partitions are unsupported.' >&2; return 1; }
            aligned=$(( (current + align - 1) / align * align ))
            if (( aligned < start )); then GAP_START+=("$aligned"); GAP_END+=("$((start-1))"); fi
            current=$((end+1)); previous=$end
        done < <(printf '%s\n' "${entries[@]}" | sort -n -k1,1)
    fi
    aligned=$(( (current + align - 1) / align * align ))
    if (( aligned <= PART_LAST )); then GAP_START+=("$aligned"); GAP_END+=("$PART_LAST"); fi
}

partition_unmounted() {
    local disk=$1
    ! lsblk -nr -o MOUNTPOINTS "$disk" | grep -q '[^[:space:]]' || {
        echo 'The selected disk has mounted filesystems or active swap.' >&2; return 1;
    }
    # Active device-mapper, RAID or other holders must not be modified.
    [[ $(lsblk -nr -o TYPE "$disk" | grep -cvE '^(disk|part)$' || true) == 0 ]] || {
        echo 'The selected disk has active device holders.' >&2; return 1;
    }
}

partition_protective_mbr() {
    # A hybrid MBR contains additional legacy entries. Do not alter such disks.
    od -An -v -tu1 -j 446 -N 64 "$1" | awk '
        { for (i = 1; i <= NF; i++) { n++; if (n % 16 == 5) { if ($i == 238) protective++; else if ($i != 0) other++ } } }
        END { exit !(n == 64 && protective == 1 && other == 0) }
    ' || { echo 'Hybrid or invalid protective MBR is unsupported.' >&2; return 1; }
}

# Linux exposes partition geometry in 512-byte units even on 4K-sector disks.
partition_kernel_matches() {
    local n node name start size factor=$((PART_SECTOR / 512))
    for n in "${!PART_NODE[@]}"; do
        node=${PART_NODE[$n]}; name=${node##*/}
        [[ -b $node && -r /sys/class/block/$name/start && -r /sys/class/block/$name/size ]] || {
            echo "Kernel partition $node is unavailable." >&2; return 1;
        }
        read -r start < "/sys/class/block/$name/start" || return 1
        read -r size < "/sys/class/block/$name/size" || return 1
        [[ $start =~ ^[0-9]+$ && $size =~ ^[0-9]+$ ]] || return 1
        (( start == PART_START[$n] * factor && size == PART_SIZE[$n] * factor )) || {
            echo "Kernel geometry for $node differs from the partition table." >&2; return 1;
        }
    done
}

partition_target_clear() {
    if findmnt -rn -o TARGET | grep -Eq '^/mnt(/|$)'; then
        echo '/mnt or a directory below it is already mounted.' >&2
        return 1
    fi
}

partition_notice() {
    if [[ ${UI_ACTIVE:-0} == 1 ]]; then UI_NOTICE=$*; else echo "$*"; fi
}

partition_ui_choice() {
    local n i size fstype parttype fslabel partlabel description mark available index region_size minimum=40961
    local -a labels=() kinds=() values=()
    if ((${#PART_NODE[@]})); then
        while read -r n; do
            read -r size fstype < <(lsblk -dnro SIZE,FSTYPE "${PART_NODE[$n]}")
            parttype=$(lsblk -dnro PARTTYPE "${PART_NODE[$n]}")
            case "${parttype,,}" in
                21686148-6449-6e6f-744e-656564454649) description='BIOS boot' ;;
                c12a7328-f81f-11d2-ba4b-00a0c93ec93b) description="EFI${fstype:+, $fstype}" ;;
                *) description=${fstype:--} ;;
            esac
            fslabel=$(lsblk -dnro LABEL "${PART_NODE[$n]}")
            partlabel=$(lsblk -dnro PARTLABEL "${PART_NODE[$n]}")
            [[ -z $fslabel ]] || description+="  label: $fslabel"
            [[ -z $partlabel || $partlabel == "$fslabel" ]] || description+="  partition: $partlabel"
            if [[ ${DELETE_PARTS[$n]:-0} == 1 ]]; then
                mark=$'\033[1;31m[x]'; labels+=("$mark ${PART_NODE[$n]}  ${size:-?}  $description  (delete)"$'\033[0m')
            else
                labels+=("[ ] ${PART_NODE[$n]}  ${size:-?}  $description")
            fi
            kinds+=(partition); values+=("$n")
        done < <(printf '%s\n' "${!PART_NODE[@]}" | sort -n)
    fi
    [[ $uefi != true ]] || minimum=43008
    for i in "${!GAP_START[@]}"; do
        available=$(( (GAP_END[i] - GAP_START[i] + 1) * PART_SECTOR / 1048576 ))
        if (( available == 0 )); then region_size='< 1 MiB'
        elif (( available < 1024 )); then region_size="$available MiB"
        else region_size="$(awk -v m="$available" 'BEGIN { printf "%.1f GiB", m / 1024 }')"; fi
        if (( available < minimum )); then region_size+=' (too small)'; fi
        labels+=("[ Free ] $region_size")
        kinds+=(region); values+=("$((i+1))")
    done
    labels+=('[ Back ]' '[ Quit ]'); kinds+=(back quit); values+=('' '')
    index=${PARTITION_CURSOR:-0}; UI_DETAILS=''
    if ((${#GAP_START[@]} == 0)); then
        UI_DETAILS=$'\033[90m  No free space. Mark partitions to make space.\033[0m'
    elif ((${#DELETE_PARTS[@]})); then
        UI_DETAILS=$'\033[90m  Free space includes marked partitions; no changes yet.\033[0m'
    fi
    ui_select "Disk $disk" 'Space: mark partitions   Enter: choose free space   [x] = delete' "$index" "${labels[@]}"
    PARTITION_CURSOR=$UI_INDEX
    case "$UI_ACTION" in
        back) action=:back; num='' ;;
        quit) action=:quit; num='' ;;
        select)
            case "${kinds[$UI_INDEX]}" in
                partition)
                    num=${values[$UI_INDEX]}
                    if [[ ${DELETE_PARTS[$num]:-0} == 1 ]]; then action=u; else action=d; fi ;;
                region) action=s; num=${values[$UI_INDEX]} ;;
                back) action=:back; num='' ;;
                quit) action=:quit; num='' ;;
            esac ;;
    esac
}

partition_free_space() {
    local disk=$1 uefi=$2 action num i start end usable boot_size root_start root_size
    local old_dump new_dump boot_uuid root_uuid boot_node root_node nodes line confirm sector node suffix verification used capacity
    local -a deletions=() summary_labels=()
    local -A PART_START=() PART_SIZE=() PART_NODE=() DELETE_PARTS=()
    local -a GAP_START=() GAP_END=()
    local PART_DUMP PART_FIRST PART_LAST PART_SECTOR
    local PARTITION_CURSOR=0 details root_gib summary_index summary_count size_answer max_gib

    PARTITION_APPLIED=0
    partition_target_clear || return 1
    partition_unmounted "$disk" || return 1
    verification=$(LC_ALL=C sfdisk --verify "$disk") || { echo 'Invalid or unsupported partition table.' >&2; return 1; }
    partition_read_table "$disk" || return 1
    partition_protective_mbr "$disk" || return 1
    partition_kernel_matches || return 1
    if [[ $verification =~ Using[[:space:]]+([0-9]+)[[:space:]]+out[[:space:]]+of[[:space:]]+([0-9]+)[[:space:]]+partitions ]]; then
        used=${BASH_REMATCH[1]}; capacity=${BASH_REMATCH[2]}
    else
        echo 'Could not verify the number of GPT partition slots.' >&2; return 1
    fi
    (( used == ${#PART_NODE[@]} )) || { echo 'Could not read all partition entries.' >&2; return 1; }
    old_dump=$PART_DUMP; sector=$PART_SECTOR

    if [[ ${UI_ACTIVE:-0} != 1 ]]; then
        echo
        echo 'Partition planner: no changes are made while you plan.'
        echo 'Optionally queue partitions for deletion, then select one resulting free region.'
        echo 'Only queued partitions will be deleted; existing partitions are not resized.'
        echo 'You will see a final summary before any disk changes.'
    fi
    while :; do
        partition_find_gaps || return 1
        if [[ ${UI_ACTIVE:-0} == 1 ]]; then
            partition_ui_choice
        else
            echo; lsblk -o NAME,PARTN,SIZE,TYPE,FSTYPE,LABEL,PARTLABEL,PARTTYPE,MOUNTPOINTS "$disk"
            echo 'Queued for deletion:'
            if ((${#DELETE_PARTS[@]})); then
                for num in "${!DELETE_PARTS[@]}"; do echo "  PARTN $num: ${PART_NODE[$num]}"; done
            else echo '  none'; fi
            echo 'Free regions after queued deletions:'
            for i in "${!GAP_START[@]}"; do
                usable=$(( (GAP_END[i] - GAP_START[i] + 1) * sector / 1048576 ))
                printf '  %s. %.1f GiB (%s MiB, sectors %s-%s)\n' "$((i+1))" "$(awk -v m="$usable" 'BEGIN { print m / 1024 }')" "$usable" "${GAP_START[$i]}" "${GAP_END[$i]}"
            done
            echo 'Choose a PARTN number from the disk list; region numbers are shown under Free regions.'
            echo '  d NUMBER  queue a partition for deletion (example: d 2 for /dev/vda2)'
            echo '  u NUMBER  undo a queued deletion'
            echo '  s NUMBER  select a free region (example: s 1)'
            echo '  :back     choose another disk (clears the queue)'
            echo '  :quit     cancel the installer; no changes have been made'
            read -r -p '> ' action num || return 3
        fi
        case "$action" in
            :back|b) partition_notice 'Returning to disk selection; queued deletions cleared.'; return 2 ;;
            :quit|q|c) echo 'Cancelled; no disk changes made.'; return 3 ;;
            d|u)
                [[ ${num:-} =~ ^[1-9][0-9]{0,5}$ && -n ${PART_NODE[${num:-0}]:-} ]] || { echo 'Invalid partition number.'; continue; }
                if [[ $action == d ]]; then DELETE_PARTS[$num]=1; else unset 'DELETE_PARTS[$num]'; fi ;;
            s)
                [[ ${num:-} =~ ^[1-9][0-9]{0,5}$ ]] || { echo 'Invalid region.'; continue; }
                i=$((num-1)); (( i < ${#GAP_START[@]} )) || { echo 'Invalid region.'; continue; }
                start=${GAP_START[$i]}; end=${GAP_END[$i]}
                if [[ $uefi == true ]]; then boot_size=$((2*1024*1024*1024/sector)); else boot_size=$((1024*1024/sector)); fi
                root_start=$((start+boot_size)); root_size=$((end-root_start+1))
                # Allows the temporary swap required by the installer on low-memory machines.
                if (( root_size * sector < 40*1024*1024*1024 )); then
                    partition_notice 'At least 40 GiB for root plus boot space is required.'; continue
                fi
                if (( capacity - used + ${#DELETE_PARTS[@]} < 2 )); then
                    partition_notice 'Two free GPT partition slots are required.'; continue
                fi
                max_gib=$((root_size * sector / 1073741824))
                while :; do
                    if [[ ${UI_ACTIVE:-0} == 1 ]]; then
                        UI_DETAILS=''
                        ui_input 'Root partition size' "Enter GiB (40-$max_gib), or leave blank for all available space." ''
                        case "$UI_ACTION" in back) size_answer=:back ;; quit) size_answer=:quit ;; select) size_answer=$UI_VALUE ;; esac
                    else
                        read -r -p "Root size in GiB (40-$max_gib; blank uses all; :back/:quit): " size_answer || return 3
                    fi
                    case "$size_answer" in
                        :back) break ;;
                        :quit) echo 'Cancelled; no disk changes made.'; return 3 ;;
                        '') break ;;
                    esac
                    if [[ $size_answer =~ ^[1-9][0-9]{0,8}$ ]] && (( size_answer >= 40 && size_answer <= max_gib )); then
                        root_size=$((size_answer * 1073741824 / sector))
                        break
                    fi
                    partition_notice "Enter a whole number from 40 to $max_gib, or leave blank."
                done
                [[ $size_answer != :back ]] || continue
                deletions=()
                for num in "${!DELETE_PARTS[@]}"; do deletions+=("$num"); done
                root_gib=$(awk -v bytes="$((root_size * sector))" 'BEGIN { printf "%.1f", bytes / 1073741824 }')
                if [[ ${UI_ACTIVE:-0} == 1 ]]; then
                    details="  Disk: $disk"$'\n'
                    summary_labels=()
                    if ((${#deletions[@]})); then
                        for num in "${deletions[@]}"; do summary_labels+=("DELETE ${PART_NODE[$num]}"); done
                    else summary_labels+=('No existing partitions will be deleted'); fi
                    details+="  New root: $root_gib GiB, ext4"$'\n'
                    if [[ $uefi == true ]]; then details+='  New boot: 2 GiB EFI'$'\n'; else details+='  New boot: 1 MiB BIOS'$'\n'; fi
                    details+=$'\n\033[1;31m  Selected data will be erased. Boot settings may change.\033[0m'
                    summary_count=${#summary_labels[@]}; summary_index=$summary_count
                    while :; do
                        UI_DETAILS=$details
                        ui_select 'Apply disk changes?' 'Review deletions below. No changes have been made yet.' "$summary_index" \
                            "${summary_labels[@]}" '[ Back ]' '[ ERASE selected data and continue ]' '[ Quit ]'
                        case "$UI_ACTION" in
                            back) confirm=:back; break ;;
                            quit) confirm=:quit; break ;;
                            select)
                                summary_index=$UI_INDEX
                                if (( UI_INDEX < summary_count )); then
                                    UI_NOTICE='Review the list, then choose a button.'
                                elif (( UI_INDEX == summary_count )); then confirm=:back; break
                                elif (( UI_INDEX == summary_count + 1 )); then confirm="APPLY $disk"; break
                                else confirm=:quit; break; fi ;;
                        esac
                    done
                    UI_DETAILS=''
                else
                    echo; echo "Disk: $disk"
                    if ((${#deletions[@]})); then
                        echo 'Partitions to delete:'
                        for num in "${deletions[@]}"; do echo "  ${PART_NODE[$num]}"; done
                    else echo 'No existing partitions will be deleted.'; fi
                    echo "New partition sectors: $start-$((root_start + root_size - 1))"
                    printf 'Root size: %s GiB\n' "$root_gib"
                    if [[ $uefi == true ]]; then echo 'Create: 2 GiB EFI partition and ext4 root'; else echo 'Create: 1 MiB BIOS boot partition and ext4 root'; fi
                    if [[ $uefi == true ]]; then
                        echo 'Installation will add a firmware boot entry and may change boot order.'
                    else
                        echo 'Installation will write GRUB boot code to this disk and may change the existing boot menu.'
                    fi
                    echo 'All data in the new partitions and queued partitions will be destroyed.'
                    echo 'Changes begin immediately after confirmation. Enter :back to revise the queue or :quit to cancel.'
                    read -r -p "Type APPLY $disk to confirm: " confirm || return 3
                fi
                case "$confirm" in
                    :back|b) partition_notice 'Returning to the partition menu; queued deletions are kept.'; continue ;;
                    :quit|q|c) echo 'Cancelled; no disk changes made.'; return 3 ;;
                esac
                [[ $confirm == "APPLY $disk" ]] || { echo 'Confirmation did not match; review the plan again.'; continue; }
                break ;;
            *) echo 'Invalid choice.' ;;
        esac
    done

    partition_target_clear || return 1
    partition_unmounted "$disk" || return 1
    partition_protective_mbr "$disk" || return 1
    new_dump=$(sfdisk --dump "$disk") || return 1
    [[ $new_dump == "$old_dump" ]] || { echo 'Partition table changed; restart planning.' >&2; return 1; }
    if [[ ${UI_ACTIVE:-0} == 1 ]]; then printf '\033[H\033[2JApplying disk changes...\n'; fi
    boot_uuid=$(cat /proc/sys/kernel/random/uuid); root_uuid=$(cat /proc/sys/kernel/random/uuid)
    PARTITION_APPLIED=1
    if ((${#deletions[@]})); then
        sfdisk --delete "$disk" "${deletions[@]}" || {
            echo 'Deleting partitions failed; inspect the disk before retrying.' >&2; return 1;
        }
    fi
    if [[ $uefi == true ]]; then
        line='C12A7328-F81F-11D2-BA4B-00A0C93EC93B'
    else
        line='21686148-6449-6E6F-744E-656564454649'
    fi
    printf 'start=%s, size=%s, type=%s, uuid=%s\nstart=%s, size=%s, type=L, uuid=%s\n' \
        "$start" "$boot_size" "$line" "$boot_uuid" "$root_start" "$root_size" "$root_uuid" |
        sfdisk --append --wipe never --wipe-partitions never "$disk" || {
            echo 'Partition changes were only partially applied; inspect the disk before retrying.' >&2; return 1;
        }
    new_dump=$(sfdisk --dump "$disk") || return 1
    while IFS= read -r line; do
        [[ $line == "$disk"*' : '* ]] || continue
        node=${line%% : *}; suffix=${node#"$disk"}; suffix=${suffix#p}
        [[ ${DELETE_PARTS[$suffix]:-0} == 1 ]] && continue
        grep -Fxq -- "$line" <<< "$new_dump" || {
            echo 'An untouched partition entry changed; nothing was formatted.' >&2; return 1;
        }
    done <<< "$old_dump"
    udevadm settle || return 1
    partition_read_table "$disk" || return 1
    partition_kernel_matches || {
        echo 'The kernel has not adopted the new table; nothing was formatted.' >&2; return 1;
    }
    nodes=$(lsblk -nrpo NAME,PARTUUID "$disk")
    boot_node=$(awk -v u="$boot_uuid" 'tolower($2)==tolower(u) {print $1}' <<< "$nodes")
    root_node=$(awk -v u="$root_uuid" 'tolower($2)==tolower(u) {print $1}' <<< "$nodes")
    [[ -b $boot_node && -b $root_node && $boot_node != "$root_node" ]] || {
        echo 'Could not identify the new partitions; nothing was formatted.' >&2; return 1;
    }
    suffix=${boot_node#"$disk"}; suffix=${suffix#p}
    [[ ${PART_START[$suffix]:-} == "$start" && ${PART_SIZE[$suffix]:-} == "$boot_size" ]] || {
        echo 'Boot partition geometry did not match the plan; nothing was formatted.' >&2; return 1;
    }
    suffix=${root_node#"$disk"}; suffix=${suffix#p}
    [[ ${PART_START[$suffix]:-} == "$root_start" && ${PART_SIZE[$suffix]:-} == "$root_size" ]] || {
        echo 'Root partition geometry did not match the plan; nothing was formatted.' >&2; return 1;
    }
    wipefs --all --force "$root_node" || return 1
    mkfs.ext4 -F "$root_node" || return 1
    if [[ $uefi == true ]]; then
        wipefs --all --force "$boot_node" || return 1
        mkfs.vfat -F 32 "$boot_node" || return 1
    fi
    mount -t ext4 "$root_node" /mnt || return 1
    if [[ $uefi == true ]]; then mkdir -p /mnt/boot; mount -t vfat "$boot_node" /mnt/boot || return 1; fi
}
