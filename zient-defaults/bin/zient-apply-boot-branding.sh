#!/usr/bin/env bash
# Zient OS — Replace Pop!_OS Plymouth Boot Splash logo with Zient OS branding
# Run inside the VM as your normal user (uses sudo internally):
#   bash zient-defaults/bin/zient-apply-boot-branding.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LOGO="${REPO_ROOT}/branding/zient-logo.png"

if [[ ! -f "${LOGO}" ]]; then
    echo "[ERROR] Missing ${LOGO}"
    exit 1
fi

echo "[1/3] Replacing boot splash logo & watermark files in /usr/share/plymouth/themes..."
# Resize a clean 160x160 boot emblem so it sits centered and crisp on Plymouth
BOOT_EMBLEM="/tmp/zient-plymouth-logo.png"
python3 - "${LOGO}" "${BOOT_EMBLEM}" <<'PYEOF'
import sys, shutil
src, dst = sys.argv[1], sys.argv[2]
try:
    from PIL import Image
    im = Image.open(src).convert("RGBA")
    im.thumbnail((160, 160), Image.Resampling.LANCZOS)
    im.save(dst, "PNG")
except Exception:
    shutil.copyfile(src, dst)
PYEOF

if [[ -d /usr/share/plymouth/themes ]]; then
    # Exact Pop!_OS 26.04 Plymouth boot image files!
    for target in \
        /usr/share/plymouth/themes/pop-basic/header-image.png \
        /usr/share/plymouth/themes/spinner/bgrt-fallback.png
    do
        if [[ -f "${target}" ]]; then
            sudo cp -f "${BOOT_EMBLEM}" "${target}"
            echo "  [OK] Replaced ${target}"
        fi
    done
    sudo find /usr/share/plymouth/themes -type f \( -name '*logo*.png' -o -name '*watermark*.png' -o -name 'pop*.png' \) \
        -exec cp -f "${BOOT_EMBLEM}" {} \;
fi
rm -f "${BOOT_EMBLEM}"

# Also replace Pop distro logo in pixmaps used by Plymouth/BGRT & GDM login
sudo mkdir -p /usr/share/pixmaps
sudo cp -f "${LOGO}" /usr/share/pixmaps/zient-logo.png
if [[ -f "${REPO_ROOT}/branding/zient-logo-text-dark.svg" ]]; then
    sudo cp -f "${REPO_ROOT}/branding/zient-logo-text-dark.svg" /usr/share/pixmaps/ubuntu-logo-text-dark.svg
fi
if [[ -f "${REPO_ROOT}/branding/zient-logo-text.svg" ]]; then
    sudo cp -f "${REPO_ROOT}/branding/zient-logo-text.svg" /usr/share/pixmaps/ubuntu-logo-text.svg
fi

echo "[2/3] Checking current Plymouth theme..."
if command -v plymouth-set-default-theme >/dev/null 2>&1; then
    echo "  Active Plymouth theme: $(plymouth-set-default-theme || true)"
fi

echo "[3/3] Rebuilding initramfs so the new Zient boot logo takes effect on reboot..."
sudo update-initramfs -u

echo ""
echo "================================================================"
echo "DONE! Reboot once to see the Zient OS logo on boot."
echo "================================================================"
