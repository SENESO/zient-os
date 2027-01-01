#!/usr/bin/env bash
# Zient OS v0.7 — macOS Visual Polish Pack
# Run INSIDE your active GNOME session (as your normal user, NO sudo prefix!):
#   bash zient-defaults/bin/zient-polish-macos-ui.sh
#
# Finishes the visual feel: crisp Inter/Arabic/Emoji/Mono fonts & RGBA rendering,
# refined Liquid Glass blur, Dock indicator dots & click actions, macOS top bar
# (12h clock + weekday + battery %), centered new windows, hot corners & animations.
set -euo pipefail

echo "[1/5] Installing crisp typography (Inter, Noto Arabic, Emoji, JetBrains Mono)..."
sudo apt-get update -y
for pkg in fonts-inter fonts-noto-core fonts-noto-color-emoji fonts-jetbrains-mono; do
    sudo apt-get install -y --no-install-recommends "${pkg}" >/dev/null 2>&1 || true
done
fc-cache -f >/dev/null 2>&1 || true

echo "[2/5] Applying macOS-grade font rendering & typography..."
gsettings set org.gnome.desktop.interface font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface document-font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface monospace-font-name "JetBrains Mono 10" || true
gsettings set org.gnome.desktop.interface font-antialiasing "rgba" || true
gsettings set org.gnome.desktop.interface font-hinting "slight" || true
gsettings set org.gnome.desktop.interface text-scaling-factor 1.0 || true
gsettings set org.gnome.desktop.interface enable-animations true || true

echo "[3/5] Refining Top Menu Bar (12h clock, weekday, battery %, hot corners)..."
gsettings set org.gnome.desktop.interface clock-format "12h" || true
gsettings set org.gnome.desktop.interface clock-show-weekday true || true
gsettings set org.gnome.desktop.interface clock-show-date true || true
gsettings set org.gnome.desktop.interface show-battery-percentage true || true
gsettings set org.gnome.desktop.interface enable-hot-corners true || true
gsettings set org.gnome.mutter center-new-windows true || true
gsettings set org.gnome.mutter edge-tiling true || true
gsettings set org.gnome.mutter dynamic-workspaces true || true

echo "[4/5] Polishing Floating Glass Dock physics & running indicator dots..."
gsettings set org.gnome.shell.extensions.dash-to-dock dock-position "BOTTOM" || true
gsettings set org.gnome.shell.extensions.dash-to-dock extend-height false || true
gsettings set org.gnome.shell.extensions.dash-to-dock dash-max-icon-size 48 || true
gsettings set org.gnome.shell.extensions.dash-to-dock icon-size-fixed true || true
gsettings set org.gnome.shell.extensions.dash-to-dock show-trash true || true
gsettings set org.gnome.shell.extensions.dash-to-dock show-mounts true || true
gsettings set org.gnome.shell.extensions.dash-to-dock running-indicator-style "DOTS" || true
gsettings set org.gnome.shell.extensions.dash-to-dock click-action "focus-minimize-or-previews" || true
gsettings set org.gnome.shell.extensions.dash-to-dock transparency-mode "FIXED" || true
gsettings set org.gnome.shell.extensions.dash-to-dock background-opacity 0.30 || true
gsettings set org.gnome.shell.extensions.dash-to-dock custom-background-color true || true
gsettings set org.gnome.shell.extensions.dash-to-dock background-color "rgb(15,23,42)" || true

echo "[5/5] Refining Liquid Glass blur (Blur my Shell)..."
gsettings set org.gnome.shell.extensions.blur-my-shell.panel blur true || true
gsettings set org.gnome.shell.extensions.blur-my-shell.panel sigma 30 || true
gsettings set org.gnome.shell.extensions.blur-my-shell.panel brightness 0.72 || true
gsettings set org.gnome.shell.extensions.blur-my-shell.dash-to-dock blur true || true
gsettings set org.gnome.shell.extensions.blur-my-shell.dash-to-dock sigma 35 || true
gsettings set org.gnome.shell.extensions.blur-my-shell.dash-to-dock brightness 0.65 || true
gsettings set org.gnome.shell.extensions.blur-my-shell.overview blur true || true
gsettings set org.gnome.shell.extensions.blur-my-shell.lockscreen blur true || true
gsettings set org.gnome.shell.extensions.blur-my-shell.applications blur true || true

echo ""
echo "================================================================"
echo "DONE! Zient OS Visual Polish Pack (v0.7) applied."
echo "================================================================"
