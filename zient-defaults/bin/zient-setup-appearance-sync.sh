#!/usr/bin/env bash
# Zient OS — Enable live Style switching (Default/Dark), Accent Colors & Background gallery
# Usage:
#   bash zient-defaults/bin/zient-setup-appearance-sync.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

echo "[1/3] Installing zient-theme-switch & zient-theme-watcher..."
sudo cp -f "${SCRIPT_DIR}/zient-theme-switch" /usr/local/bin/zient-theme-switch
sudo cp -f "${SCRIPT_DIR}/zient-theme-watcher" /usr/local/bin/zient-theme-watcher
sudo chmod +x /usr/local/bin/zient-theme-switch /usr/local/bin/zient-theme-watcher

mkdir -p "${HOME}/.config/autostart"
if [[ ! -w "${HOME}/.config/autostart" ]]; then
    sudo chown -R "$(id -u):$(id -g)" "${HOME}/.config/autostart"
fi
cp -f "${REPO_ROOT}/zient-defaults/autostart/zient-theme-watcher.desktop" "${HOME}/.config/autostart/zient-theme-watcher.desktop"

echo "[2/3] Registering Zient wallpapers in Settings -> Appearance -> Background..."
sudo mkdir -p /usr/share/backgrounds/zient /usr/share/gnome-background-properties
if [[ -f "${REPO_ROOT}/branding/zient-wallpaper-light.png" ]]; then
    sudo cp -f "${REPO_ROOT}/branding/zient-wallpaper-light.png" /usr/share/backgrounds/zient/zient-wallpaper-light.png
fi
if [[ -f "${REPO_ROOT}/branding/zient-wallpaper-dark.png" ]]; then
    sudo cp -f "${REPO_ROOT}/branding/zient-wallpaper-dark.png" /usr/share/backgrounds/zient/zient-wallpaper-dark.png
fi

sudo tee /usr/share/gnome-background-properties/zient.xml >/dev/null <<'EOF'
<?xml version="1.0"?>
<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">
<wallpapers>
  <wallpaper deleted="false">
    <name>Zient Liquid Glass</name>
    <filename>/usr/share/backgrounds/zient/zient-wallpaper-light.png</filename>
    <filename-dark>/usr/share/backgrounds/zient/zient-wallpaper-dark.png</filename-dark>
    <options>zoom</options>
    <pcolor>#1D1D1F</pcolor>
    <scolor>#007AFF</scolor>
  </wallpaper>
  <wallpaper deleted="false">
    <name>Zient Light</name>
    <filename>/usr/share/backgrounds/zient/zient-wallpaper-light.png</filename>
    <options>zoom</options>
  </wallpaper>
  <wallpaper deleted="false">
    <name>Zient Dark</name>
    <filename>/usr/share/backgrounds/zient/zient-wallpaper-dark.png</filename>
    <options>zoom</options>
  </wallpaper>
</wallpapers>
EOF

echo "[3/3] Starting live theme watcher..."
pkill -f zient-theme-watcher >/dev/null 2>&1 || true
nohup /usr/local/bin/zient-theme-watcher >/dev/null 2>&1 &

echo ""
echo "================================================================"
echo "DONE! Now:"
echo "  - Settings -> Appearance -> Default / Dark switches everything automatically"
echo "  - Control Center -> Dark Style switches everything automatically"
echo "  - Settings -> Appearance -> Background now shows Zient wallpapers"
echo "================================================================"
