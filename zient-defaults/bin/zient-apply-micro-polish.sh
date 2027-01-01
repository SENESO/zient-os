#!/usr/bin/env bash
# Zient OS — Micro-Interactions, System Sounds, Finder Layout & GDM Login Polish
# Run with sudo inside the VM:
#   sudo bash zient-defaults/bin/zient-apply-micro-polish.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: Please run with sudo: sudo bash $0"
    exit 1
fi

REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || echo zient)}"
USER_ID="$(id -u "${REAL_USER}" 2>/dev/null || echo 1000)"
REAL_HOME="$(getent passwd "${REAL_USER}" | cut -d: -f6)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

echo "[1/4] Enabling macOS-style audio feedback & power/battery micro-polish..."
sudo -u "${REAL_USER}" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_ID}/bus" bash -c '
    gsettings set org.gnome.desktop.sound event-sounds true || true
    gsettings set org.gnome.desktop.sound input-feedback-sounds true || true
    gsettings set org.gnome.desktop.interface show-battery-percentage true || true
    gsettings set org.gnome.desktop.interface enable-animations true || true
    gsettings set org.gnome.settings-daemon.plugins.power power-button-action "interactive" || true
    gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type "nothing" || true
' || true

echo "[2/4] Configuring Finder (Nautilus) layout, thumbnails & Quick Look ergonomics..."
sudo -u "${REAL_USER}" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_ID}/bus" bash -c '
    gsettings set org.gnome.nautilus.preferences default-folder-viewer "icon-view" || true
    gsettings set org.gnome.nautilus.preferences show-image-thumbnails "always" || true
    gsettings set org.gnome.nautilus.preferences show-create-link true || true
    gsettings set org.gnome.nautilus.preferences show-delete-permanently true || true
    gsettings set org.gnome.nautilus.preferences show-hidden-files false || true
    gsettings set org.gnome.nautilus.icon-view default-zoom-level "medium" || true
' || true

echo "[3/4] Installing WhiteSur GDM login theme with Zient dark wallpaper (if available)..."
if [[ -f "${REAL_HOME}/WhiteSur-gtk-theme/tweaks.sh" && -f "${REPO_ROOT}/branding/zient-wallpaper-dark.png" ]]; then
    bash "${REAL_HOME}/WhiteSur-gtk-theme/tweaks.sh" -g -b "${REPO_ROOT}/branding/zient-wallpaper-dark.png" || \
        echo "  (Note: GDM theme tweak skipped if display manager is not gdm3)"
fi

echo "[4/4] Re-installing updated GTK4 Zient Bridge & Control Center..."
mkdir -p /opt/zient-bridge /opt/zient-center
cp -r "${REPO_ROOT}/zient-bridge/zient_bridge" /opt/zient-bridge/
cp -r "${REPO_ROOT}/zient-center/zient_center" /opt/zient-center/

echo ""
echo "================================================================"
echo "DONE! Micro-polish, sounds, Finder layout & GTK4 apps updated."
echo "================================================================"
