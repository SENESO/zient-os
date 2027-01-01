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
if [[ -d /usr/share/plymouth/themes ]]; then
    sudo find /usr/share/plymouth/themes -type f \( -name '*logo*.png' -o -name '*watermark*.png' -o -name 'pop*.png' \) \
        -exec cp -f "${LOGO}" {} \;
fi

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
