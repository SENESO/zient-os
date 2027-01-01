#!/usr/bin/env bash
set -euo pipefail

SRC_ISO="/mnt/d/win/Zient/out/zient-os-26.04-v0.4.iso"
OUT_ISO="/mnt/d/win/Zient/out/zient-os-26.04-v0.4-bootable.iso"
WORK="$(mktemp -d /tmp/zient-patch.XXXXXX)"
cleanup() {
    umount -lf "${WORK}/mnt" 2>/dev/null || true
    rm -rf "${WORK}"
}
trap cleanup EXIT

mkdir -p "${WORK}/mnt"
mount -o loop,ro "${SRC_ISO}" "${WORK}/mnt"
cp "${WORK}/mnt/boot/grub/grub.cfg" "${WORK}/grub.cfg"
cp "${WORK}/mnt/isolinux/isolinux.cfg" "${WORK}/isolinux.cfg"
umount "${WORK}/mnt"

chmod u+w "${WORK}/grub.cfg" "${WORK}/isolinux.cfg"
sed -i \
    -e 's/CDLABEL=Pop_OS_26.04_amd64/CDLABEL=ZIENT_OS_26_04/g' \
    -e 's/Try or Install Pop_OS/Try or Install Zient OS/g' \
    -e 's/hostname=pop-os/hostname=zient-os/g' \
    -e 's/username=pop-os/username=zient/g' \
    "${WORK}/grub.cfg" "${WORK}/isolinux.cfg"

echo "=== VERIFYING NEW GRUB.CFG ==="
tail -n 6 "${WORK}/grub.cfg"
echo "=== VERIFYING NEW ISOLINUX.CFG ==="
cat "${WORK}/isolinux.cfg"

rm -f "${OUT_ISO}"
xorriso \
    -indev "${SRC_ISO}" \
    -outdev "${OUT_ISO}" \
    -boot_image any keep \
    -map "${WORK}/grub.cfg" /boot/grub/grub.cfg \
    -map "${WORK}/isolinux.cfg" /isolinux/isolinux.cfg

echo "=== DONE: ${OUT_ISO} ==="
