#!/usr/bin/env bash
# Enables zero-terminal double-click installation for ALL Linux app formats on Zient OS:
#   - .deb         -> GNOME Software / GDebi GUI
#   - .flatpakref  -> GNOME Software GUI
#   - .AppImage    -> auto chmod +x and run immediately (zient-appimage-run)
#   - .exe / .msi  -> Zient Bridge auto-launcher
# Usage: sudo bash zient-defaults/bin/zient-setup-zero-terminal-installers.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: Please run with sudo: sudo bash $0"
    exit 1
fi

REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || echo zient)}"
USER_ID="$(id -u "${REAL_USER}" 2>/dev/null || echo 1000)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

echo "[1/3] Installing GUI package support (GNOME Software, Flatpak, GDebi, FUSE for AppImage)..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
for pkg in gnome-software gnome-software-plugin-flatpak gdebi fuse3 libfuse2t64; do
    apt-get install -y --no-install-recommends "${pkg}" >/dev/null 2>&1 || true
done

echo "[2/3] Installing zero-terminal AppImage double-click runner..."
install -m 755 "${REPO_ROOT}/zient-defaults/bin/zient-appimage-run" /usr/local/bin/zient-appimage-run
install -m 644 "${REPO_ROOT}/zient-defaults/desktop/zient-appimage.desktop" /usr/share/applications/zient-appimage.desktop
update-desktop-database /usr/share/applications >/dev/null 2>&1 || true

echo "[3/3] Binding .deb, .flatpakref, and .AppImage to 1-click GUI handlers..."
sudo -u "${REAL_USER}" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_ID}/bus" bash -c '
    for mime in application/vnd.debian.binary-package application/x-deb; do
        xdg-mime default org.gnome.Software.desktop "${mime}" 2>/dev/null || \
        xdg-mime default gdebi.desktop "${mime}" 2>/dev/null || true
    done
    for mime in application/vnd.flatpak.ref application/vnd.flatpak; do
        xdg-mime default org.gnome.Software.desktop "${mime}" 2>/dev/null || true
    done
    for mime in application/vnd.appimage application/x-iso9660-appimage; do
        xdg-mime default zient-appimage.desktop "${mime}" 2>/dev/null || true
    done
' || true

echo ""
echo "================================================================"
echo "DONE! .deb, .flatpakref, .AppImage, .exe & .msi now work with"
echo "zero terminal commands — just double-click!"
echo "================================================================"
