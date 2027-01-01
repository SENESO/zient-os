#!/usr/bin/env bash
# Reproducible Zient OS ISO Builder (based on Pop!_OS 24.04 LTS ISO)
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

echo "[2/6] Extracting ISO contents..."
rsync -a --exclude=/casper/filesystem.squashfs "${MNT_ISO}/" "${ISO_EXTRACT}/"

SQUASH_FILE="$(find "${MNT_ISO}" -name 'filesystem.squashfs' | head -n1)"
if [[ -z "${SQUASH_FILE}" ]]; then
    echo "ERROR: Could not locate filesystem.squashfs in source ISO."
    exit 1
fi

echo "[3/6] Unpacking filesystem.squashfs..."
unsquashfs -d "${SQUASH_ROOT}" "${SQUASH_FILE}"

echo "[4/6] Customizing Zient OS inside chroot..."
cp -r "${REPO_ROOT}" "${SQUASH_ROOT}/tmp/zient-src"
cp /etc/resolv.conf "${SQUASH_ROOT}/etc/resolv.conf" || true
for mp in dev proc sys run; do
    mount --bind "/${mp}" "${SQUASH_ROOT}/${mp}"
done
mount --bind /dev/pts "${SQUASH_ROOT}/dev/pts"

chroot "${SQUASH_ROOT}" /bin/bash /tmp/zient-src/build/chroot-customize.sh

for mp in dev/pts dev proc sys run; do
    umount -lf "${SQUASH_ROOT}/${mp}"
done

echo "[5/6] Repacking filesystem.squashfs..."
mkdir -p "${ISO_EXTRACT}/casper"
mksquashfs "${SQUASH_ROOT}" "${ISO_EXTRACT}/casper/filesystem.squashfs" -comp zstd -Xcompression-level 15 -noappend
printf "%s\n" "$(du -sx --block-size=1 "${SQUASH_ROOT}" | cut -f1)" > "${ISO_EXTRACT}/casper/filesystem.size"

echo "[6/6] Generating bootable hybrid ISO: ${OUTPUT_ISO}"
xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "ZIENT_OS_24_04" \
    -eltorito-boot boot/grub/i386-pc/eltorito.img \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot \
    -e EFI/boot/bootx64.efi \
    -no-emul-boot -isohybrid-gpt-basdat \
    -output "${OUTPUT_ISO}" \
    "${ISO_EXTRACT}"

echo "SUCCESS: Built ${OUTPUT_ISO}"
