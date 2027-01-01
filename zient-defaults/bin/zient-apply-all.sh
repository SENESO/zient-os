#!/usr/bin/env bash
# Zient OS — Master One-Command Setup (macOS UI + Windows+macOS Shortcuts + Zero-Terminal + Identity)
# Usage: sudo bash zient-defaults/bin/zient-apply-all.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: Please run with sudo: sudo bash $0"
    exit 1
fi

REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || echo zient)}"
USER_ID="$(id -u "${REAL_USER}" 2>/dev/null || echo 1000)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== [1/5] Applying Zient macOS Edition (GNOME + WhiteSur + Dock + Blur) ==="
bash "${SCRIPT_DIR}/zient-apply-macos-edition.sh"

echo "=== [2/5] Applying Visual Polish Pack (Fonts + Clean CSS + Glass Blur) ==="
sudo -u "${REAL_USER}" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_ID}/bus" \
    bash "${SCRIPT_DIR}/zient-polish-macos-ui.sh" || true

echo "=== [3/5] Replacing COSMIC defaults with GTK4 macOS apps ==="
sudo -u "${REAL_USER}" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_ID}/bus" \
    bash "${SCRIPT_DIR}/zient-replace-cosmic-defaults.sh" || true

echo "=== [4/5] Finalizing Zient OS identity, SVG logo, Bridge & .exe/.msi ==="
bash "${SCRIPT_DIR}/zient-finalize-identity.sh"

echo "=== [5/5] Enabling zero-terminal installers (.deb, .flatpakref, .AppImage) & shortcuts ==="
bash "${SCRIPT_DIR}/zient-setup-zero-terminal-installers.sh"

sudo -u "${REAL_USER}" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_ID}/bus" bash -c '
    gsettings set org.gnome.desktop.wm.keybindings close "['"'"'<Alt>F4'"'"', '"'"'<Super>q'"'"']" || true
    gsettings set org.gnome.desktop.wm.keybindings show-desktop "['"'"'<Super>d'"'"']" || true
    gsettings set org.gnome.desktop.wm.keybindings maximize "['"'"'<Super>Up'"'"']" || true
    gsettings set org.gnome.desktop.wm.keybindings unmaximize "['"'"'<Super>Down'"'"']" || true
    gsettings set org.gnome.mutter.keybindings toggle-tiled-left "['"'"'<Super>Left'"'"']" || true
    gsettings set org.gnome.mutter.keybindings toggle-tiled-right "['"'"'<Super>Right'"'"']" || true
    gsettings set org.gnome.desktop.wm.keybindings switch-input-source "['"'"'<Alt>Shift_L'"'"', '"'"'<Super>space'"'"']" || true
    gsettings set org.gnome.settings-daemon.plugins.media-keys home "['"'"'<Super>e'"'"']" || true
    gsettings set org.gnome.settings-daemon.plugins.media-keys control-center "['"'"'<Super>i'"'"']" || true
    gsettings set org.gnome.settings-daemon.plugins.media-keys screensaver "['"'"'<Super>l'"'"']" || true
    gsettings set org.gnome.settings-daemon.plugins.media-keys terminal "['"'"'<Primary><Alt>t'"'"']" || true
    gsettings set org.gnome.shell.keybindings show-screenshot-ui "['"'"'<Super><Shift>s'"'"', '"'"'Print'"'"']" || true
    gsettings set org.gnome.desktop.wm.keybindings switch-windows "['"'"'<Alt>Tab'"'"']" || true
    gsettings set org.gnome.desktop.wm.keybindings switch-windows-backward "['"'"'<Alt><Shift>Tab'"'"']" || true
' || true

echo ""
echo "================================================================"
echo "COMPLETE! Zient OS is fully configured."
echo "Restart once to enjoy the finished macOS + Windows experience!"
echo "================================================================"
