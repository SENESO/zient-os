#!/usr/bin/env bash
# Run INSIDE your active GNOME session (as your normal user, NO sudo!):
#   bash zient-defaults/bin/zient-enable-macos-dock.sh
#
# Enables the real macOS Dock (Dash to Dock), Liquid Glass blur (Blur my Shell),
# left traffic-light buttons, WhiteSur theme/icons/cursors, and Zient wallpapers.
set -euo pipefail

echo "[1/4] Installing Dash to Dock & Blur my Shell (Liquid Glass) packages if needed..."
sudo apt-get update -y
for pkg in gnome-shell-extension-dashtodock gnome-shell-extension-blur-my-shell gnome-shell-extension-user-theme gnome-shell-extension-manager; do
    sudo apt-get install -y --no-install-recommends "${pkg}" >/dev/null 2>&1 || true
done

echo "[2/4] Enabling GNOME macOS extensions..."
for ext in \
    dash-to-dock@micxgx.gmail.com \
    blur-my-shell@aunetx \
    user-theme@gnome-shell-extensions.gcampax.github.com
do
    gnome-extensions enable "${ext}" 2>/dev/null || echo "  (enable '${ext}' via Extension Manager if newly installed)"
done

echo "[3/4] Applying WhiteSur theme, traffic-light buttons, icons, cursors & Zient wallpapers..."
gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:" || true
gsettings set org.gnome.desktop.interface gtk-theme "WhiteSur-Dark" || true
gsettings set org.gnome.desktop.interface icon-theme "WhiteSur-dark" || true
gsettings set org.gnome.desktop.interface cursor-theme "WhiteSur-cursors" || true
gsettings set org.gnome.desktop.interface font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" || true
gsettings set org.gnome.shell.extensions.user-theme name "WhiteSur-Dark" || true

if [[ -f /usr/share/backgrounds/zient/zient-wallpaper-dark.png ]]; then
    gsettings set org.gnome.desktop.background picture-uri-dark "file:///usr/share/backgrounds/zient/zient-wallpaper-dark.png" || true
fi
if [[ -f /usr/share/backgrounds/zient/zient-wallpaper-light.png ]]; then
    gsettings set org.gnome.desktop.background picture-uri "file:///usr/share/backgrounds/zient/zient-wallpaper-light.png" || true
fi

echo "[4/4] Configuring Floating Glass Dock & Liquid Glass blur..."
gsettings set org.gnome.shell.extensions.dash-to-dock dock-position "BOTTOM" || true
gsettings set org.gnome.shell.extensions.dash-to-dock extend-height false || true
gsettings set org.gnome.shell.extensions.dash-to-dock dock-fixed true || true
gsettings set org.gnome.shell.extensions.dash-to-dock dash-max-icon-size 48 || true
gsettings set org.gnome.shell.extensions.dash-to-dock show-trash true || true
gsettings set org.gnome.shell.extensions.dash-to-dock transparency-mode "DYNAMIC" || true
gsettings set org.gnome.shell.extensions.dash-to-dock background-opacity 0.35 || true
gsettings set org.gnome.shell.extensions.dash-to-dock custom-background-color true || true
gsettings set org.gnome.shell.extensions.dash-to-dock background-color "rgb(15,23,42)" || true

gsettings set org.gnome.shell.extensions.blur-my-shell.panel blur true || true
gsettings set org.gnome.shell.extensions.blur-my-shell.dash-to-dock blur true || true
gsettings set org.gnome.shell.extensions.blur-my-shell.overview blur true || true
gsettings set org.gnome.desktop.peripherals.touchpad natural-scroll true || true
gsettings set org.gnome.desktop.peripherals.touchpad tap-to-click true || true
gsettings set org.gnome.nautilus.preferences show-hidden-files false || true

echo ""
echo "DONE! If the Dock or Blur doesn't appear right away, Log Out and Log In once."
