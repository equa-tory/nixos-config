#!/usr/bin/env bash
set -euo pipefail
if [[ -d /run/current-system/sw/bin ]]; then PATH="/run/current-system/sw/bin:$PATH"; fi
repo=$(cd "$(dirname "$0")/.." && pwd)
source "$repo/packages/partition-free.sh"
tmpdir=$(mktemp -d)
trap 'rm -rf -- "$tmpdir"' EXIT
image="$tmpdir/disk.img"
truncate -s 60G "$image"
printf 'label: gpt\nunit: sectors\n\nstart=2048,size=2097152,type=L\nstart=4194304,size=2097152,type=L\nstart=112000000,size=2097152,type=L\n' | sfdisk "$image" >/dev/null
printf 'keep-first' | dd of="$image" bs=1 seek=1048576 conv=notrunc status=none
printf 'keep-last' | dd of="$image" bs=1 seek=$((112000000*512)) conv=notrunc status=none
before=$(sfdisk --dump "$image")
declare -A PART_START=() PART_SIZE=() PART_NODE=() DELETE_PARTS=()
declare -a GAP_START=() GAP_END=()
partition_read_table "$image"
partition_protective_mbr "$image"
partition_find_gaps
[[ ${#GAP_START[@]} -eq 3 ]]
DELETE_PARTS[2]=1
partition_find_gaps
[[ ${#GAP_START[@]} -eq 2 && ${GAP_START[0]} -eq 2099200 && ${GAP_END[0]} -eq 111999999 ]]
unset 'DELETE_PARTS[2]'
partition_find_gaps
[[ ${#GAP_START[@]} -eq 3 ]]
# Cancellation and too-small selection do not modify any partition table.
(
    partition_target_clear() { return 0; }
    partition_unmounted() { return 0; }
    partition_kernel_matches() { return 0; }
    lsblk() { return 0; }
    partition_free_space "$image" false <<<'d 2
u 2
s 1
c' > "$tmpdir/output" && exit 1 || :
)
grep -q 'At least 40 GiB' "$tmpdir/output"
grep -q 'Cancelled; no disk changes made' "$tmpdir/output"
[[ $(sfdisk --dump "$image") == "$before" ]]
# Returning from the final summary keeps the queue, where it can be undone.
(
    partition_target_clear() { return 0; }
    partition_unmounted() { return 0; }
    partition_kernel_matches() { return 0; }
    lsblk() { return 0; }
    partition_free_space "$image" false <<<'d 2
s 1
45
:back
u 2
:quit' > "$tmpdir/back-output" && exit 1 || :
)
grep -q 'Root size: 45.0 GiB' "$tmpdir/back-output"
grep -q 'queued deletions are kept' "$tmpdir/back-output"
grep -q 'Cancelled; no disk changes made' "$tmpdir/back-output"
[[ $(sfdisk --dump "$image") == "$before" ]]
# The operations used by the installer must preserve unrelated GPT entries and data.
sfdisk --delete "$image" 2 >/dev/null
printf 'start=2099200,size=2048,type=21686148-6449-6E6F-744E-656564454649,uuid=24d7b29b-ce2d-49d5-a344-14b6ed83dedd\nstart=2101248,size=109898752,type=L,uuid=8876b04d-feb5-4f4b-9a7b-8ab27b20798c\n' | sfdisk --append --wipe never --wipe-partitions never "$image" >/dev/null
sfdisk --verify "$image" >/dev/null
[[ $(dd if="$image" bs=1 skip=1048576 count=10 status=none) == keep-first ]]
[[ $(dd if="$image" bs=1 skip=$((112000000*512)) count=9 status=none) == keep-last ]]
after=$(sfdisk --dump "$image")
for n in 1 3; do
    [[ $(grep -F "$image$n :" <<< "$before") == "$(grep -F "$image$n :" <<< "$after")" ]]
done
# MBR is rejected, and an additional MBR entry on GPT is rejected as hybrid.
mbr="$tmpdir/mbr.img"; truncate -s 1G "$mbr"
printf 'label: dos\n\nsize=100M,type=83\n' | sfdisk "$mbr" >/dev/null
if partition_read_table "$mbr" 2>/dev/null; then echo 'MBR accepted' >&2; exit 1; fi
printf '\203' | dd of="$image" bs=1 seek=466 conv=notrunc status=none
if partition_protective_mbr "$image" 2>/dev/null; then echo 'Hybrid MBR accepted' >&2; exit 1; fi
# Even a large free region is unusable without two GPT entry slots.
slots="$tmpdir/slots.img"; truncate -s 60G "$slots"
{ printf 'label: gpt\nunit: sectors\n\n'; for ((i=0; i<127; i++)); do echo 'size=2048,type=L'; done; } | sfdisk "$slots" >/dev/null
slots_before=$(sfdisk --dump "$slots")
(
    partition_target_clear() { return 0; }
    partition_unmounted() { return 0; }
    partition_kernel_matches() { return 0; }
    lsblk() { return 0; }
    partition_free_space "$slots" false <<<'s 1
c' > "$tmpdir/slots-output" && exit 1 || :
)
grep -q 'Two free GPT partition slots are required' "$tmpdir/slots-output"
[[ $(sfdisk --dump "$slots") == "$slots_before" ]]
echo 'Partition planning tests passed.'
