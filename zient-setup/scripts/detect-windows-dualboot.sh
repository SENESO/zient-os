#!/usr/bin/env bash
# Safely detects an existing Windows Boot Manager on EFI partitions without modifying disk contents.
set -euo pipefail

FOUND=0
while IFS= read -r line; do
    dev="$(echo "$line" | awk '{print $1}')"
    fstype="$(echo "$line" | awk '{print $2}')"
    mountpoint="$(echo "$line" | awk '{print $3}')"
    [[ "$fstype" != "vfat" ]] && continue

    temp_mnt=""
    target_mnt="$mountpoint"
    if [[ -z "$target_mnt" ]]; then
        temp_mnt="$(mktemp -d /tmp/zient-efi.XXXXXX)"
        if mount -o ro "$dev" "$temp_mnt" 2>/dev/null; then
            target_mnt="$temp_mnt"
        else
            rmdir "$temp_mnt"
            continue
        fi
    fi

    if [[ -f "${target_mnt}/EFI/Microsoft/Boot/bootmgfw.efi" ]]; then
        echo "WINDOWS_FOUND=${dev}"
        FOUND=1
    fi

    if [[ -n "$temp_mnt" ]]; then
        umount "$temp_mnt" 2>/dev/null || true
        rmdir "$temp_mnt" 2>/dev/null || true
    fi
done < <(lsblk -rn -o PATH,FSTYPE,MOUNTPOINT)

if [[ "$FOUND" -eq 0 ]]; then
    echo "WINDOWS_FOUND=NONE"
fi
