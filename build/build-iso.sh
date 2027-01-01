#!/usr/bin/env bash
# Reproducible Zient OS ISO Builder (supports Pop!_OS 24.04 & 26.04 ISOs)
# Usage: sudo bash build/build-iso.sh <input-pop-os.iso> <output-zient-os.iso>
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: sudo bash $0 <input-pop-os.iso> <output-zient-os.iso>"
    exit 1
fi

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: This script must be run as root (sudo)."
    exit 1
fi

INPUT_ISO="$(realpath "$1")"
OUTPUT_ISO="$(realpath -m "$2")"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
WORK_ROOT="${ZIENT_WORK_DIR:-/tmp}"
mkdir -p "${WORK_ROOT}"
WORK_DIR="$(mktemp -d "${WORK_ROOT}/zient-build.XXXXXX")"
ISO_EXTRACT="${WORK_DIR}/iso"
SQUASH_ROOT="${WORK_DIR}/squashfs-root"
MNT_ISO="${WORK_DIR}/mnt"

cleanup() {
    set +e
    for mp in dev/pts dev proc sys run; do
        mountpoint -q "${SQUASH_ROOT}/${mp}" && umount -lf "${SQUASH_ROOT}/${mp}"
    done
    mountpoint -q "${MNT_ISO}" && umount "${MNT_ISO}"
    rm -rf "${WORK_DIR}"
}
trap cleanup EXIT

mkdir -p "${ISO_EXTRACT}" "${MNT_ISO}" "$(dirname "${OUTPUT_ISO}")"

echo "[1/6] Mounting source Pop!_OS ISO..."
mount -o loop,ro "${INPUT_ISO}" "${MNT_ISO}"

SQUASH_FILE="$(find "${MNT_ISO}" -name 'filesystem.squashfs' -print -quit)"
if [[ -z "${SQUASH_FILE}" ]]; then
    echo "ERROR: Could not locate filesystem.squashfs in source ISO."
    exit 1
fi
SQUASH_REL="${SQUASH_FILE#${MNT_ISO}/}"
SQUASH_DIR_REL="$(dirname "${SQUASH_REL}")"
echo "      Detected squashfs: ${SQUASH_REL}"

echo "[2/6] Extracting ISO contents..."
rsync -a --exclude="/${SQUASH_REL}" "${MNT_ISO}/" "${ISO_EXTRACT}/"

echo "[3/6] Unpacking filesystem.squashfs..."
unsquashfs -d "${SQUASH_ROOT}" "${SQUASH_FILE}"

echo "[4/6] Customizing Zient OS inside chroot..."
mkdir -p "${SQUASH_ROOT}/tmp/zient-src"
rsync -a \
    --exclude='*.iso' \
    --exclude='out/' \
    --exclude='dist/' \
    --exclude='.git/' \
    --exclude='__pycache__/' \
    "${REPO_ROOT}/" "${SQUASH_ROOT}/tmp/zient-src/"

if [[ -L "${SQUASH_ROOT}/etc/resolv.conf" || ! -e "${SQUASH_ROOT}/etc/resolv.conf" ]]; then
    rm -f "${SQUASH_ROOT}/etc/resolv.conf"
fi
cp /etc/resolv.conf "${SQUASH_ROOT}/etc/resolv.conf" || true

for mp in dev proc sys run; do
    mount --bind "/${mp}" "${SQUASH_ROOT}/${mp}"
done
mount --bind /dev/pts "${SQUASH_ROOT}/dev/pts"

chroot "${SQUASH_ROOT}" /bin/bash /tmp/zient-src/build/chroot-customize.sh

for mp in dev/pts dev proc sys run; do
    umount -lf "${SQUASH_ROOT}/${mp}"
done

echo "[5/6] Repacking filesystem.squashfs & updating boot labels..."
mkdir -p "${ISO_EXTRACT}/${SQUASH_DIR_REL}"
mksquashfs "${SQUASH_ROOT}" "${ISO_EXTRACT}/${SQUASH_REL}" -comp zstd -Xcompression-level 12 -noappend
printf "%s\n" "$(du -sx --block-size=1 "${SQUASH_ROOT}" | cut -f1)" > "${ISO_EXTRACT}/${SQUASH_DIR_REL}/filesystem.size"

NEW_VOLID="ZIENT_OS_26_04"
SRC_VOLID="$(xorriso -indev "${INPUT_ISO}" -pvd_info 2>/dev/null | sed -n "s/^Volume id[[:space:]]*:[[:space:]]*'\([^']*\)'.*/\1/p" | head -n1)"
for cfg in "${ISO_EXTRACT}/boot/grub/grub.cfg" "${ISO_EXTRACT}/isolinux/isolinux.cfg"; do
    if [[ -f "${cfg}" ]]; then
        chmod u+w "${cfg}"
        if [[ -n "${SRC_VOLID}" ]]; then
            sed -i "s/CDLABEL=${SRC_VOLID}/CDLABEL=${NEW_VOLID}/g" "${cfg}"
        fi
        sed -i "s/Try or Install Pop_OS/Try or Install Zient OS/g" "${cfg}"
        sed -i "s/hostname=pop-os/hostname=zient-os/g" "${cfg}"
        sed -i "s/username=pop-os/username=zient/g" "${cfg}"
    fi
done

echo "[6/6] Generating bootable hybrid ISO: ${OUTPUT_ISO}"
BIOS_ARGS=()
if [[ -f "${ISO_EXTRACT}/isolinux/isolinux.bin" ]]; then
    BIOS_ARGS=(-b isolinux/isolinux.bin -c isolinux/boot.cat -no-emul-boot -boot-load-size 4 -boot-info-table)
elif [[ -f "${ISO_EXTRACT}/boot/grub/i386-pc/eltorito.img" ]]; then
    BIOS_ARGS=(-eltorito-boot boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table)
fi

EFI_ARGS=()
if [[ -f "${ISO_EXTRACT}/boot/grub/efi.img" ]]; then
    EFI_ARGS=(-eltorito-alt-boot -e boot/grub/efi.img -no-emul-boot -isohybrid-gpt-basdat)
elif [[ -f "${ISO_EXTRACT}/efi/boot/bootx64.efi" ]]; then
    EFI_ARGS=(-eltorito-alt-boot -e efi/boot/bootx64.efi -no-emul-boot -isohybrid-gpt-basdat)
elif [[ -f "${ISO_EXTRACT}/EFI/boot/bootx64.efi" ]]; then
    EFI_ARGS=(-eltorito-alt-boot -e EFI/boot/bootx64.efi -no-emul-boot -isohybrid-gpt-basdat)
fi

xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "${NEW_VOLID}" \
    "${BIOS_ARGS[@]}" \
    "${EFI_ARGS[@]}" \
    -output "${OUTPUT_ISO}" \
    "${ISO_EXTRACT}"

echo "SUCCESS: Built ${OUTPUT_ISO}"
