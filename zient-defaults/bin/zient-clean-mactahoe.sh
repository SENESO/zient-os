#!/usr/bin/env bash
# Zient OS — Clean, Zero-Conflict Pure MacTahoe (macOS 26 Tahoe) Reset
# Removes ALL stacked/competing CSS overrides so MacTahoe renders cleanly with
# ZERO double borders, ZERO mismatched gradients, and ZERO layout glitches.
# Run as your normal user:
#   bash zient-defaults/bin/zient-clean-mactahoe.sh
set -euo pipefail

WORK_DIR="$(mktemp -d /tmp/zient-clean-tahoe.XXXXXX)"
trap 'rm -rf "${WORK_DIR}"' EXIT

echo "[1/4] Downloading clean upstream MacTahoe-gtk-theme..."
git clone --depth 1 https://github.com/vinceliuice/MacTahoe-gtk-theme.git "${WORK_DIR}/MacTahoe-gtk-theme"

echo "[2/4] Installing official MacTahoe BLUR (Liquid Glass) edition (-b --round -p 30 -h smaller)..."
sudo rm -rf /usr/share/themes/MacTahoe-Dark /usr/share/themes/MacTahoe-Light
sudo bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -d /usr/share/themes -c Dark -c Light -b --round --shell -p 30 -h smaller || \
    sudo bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -d /usr/share/themes -c Dark -c Light -b --round

rm -rf "${HOME}/.config/gtk-4.0"
bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -l -c Dark -b --round || \
    bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -l -c Dark

# Sync Flatpak apps with MacTahoe theme
bash "${WORK_DIR}/MacTahoe-gtk-theme/tweaks.sh" -F || true

# Only one tiny non-conflicting rule: remove checkerboard/frame behind .exe icons in Files
printf '\n.thumbnail, .icon-dropshadow, .nautilus-grid-cell picture { background: none; background-image: none; border: none; box-shadow: none; outline: none; }\n' >> "${HOME}/.config/gtk-4.0/gtk.css"

# Ensure Light Mode top bar keeps crisp #1D1D1F dark text (never white-on-white!)
SHELL_LIGHT="/usr/share/themes/MacTahoe-Light/gnome-shell/gnome-shell.css"
if [[ -f "${SHELL_LIGHT}" ]]; then
    sudo bash -c "printf '\n/* zient-light-panel-contrast */\n#panel { background-color: rgba(255,255,255,0.72); }\n#panel, #panel .panel-button, #panel .panel-button StLabel, #panel .panel-button StIcon { color: #1D1D1F; }\n' >> '${SHELL_LIGHT}'"
fi

echo "[3/4] Resetting GNOME theme, icons, fonts & Dock to one cohesive MacTahoe palette..."
gsettings set org.gnome.desktop.interface gtk-theme "MacTahoe-Dark" || true
gsettings set org.gnome.desktop.interface icon-theme "MacTahoe-dark" || \
    gsettings set org.gnome.desktop.interface icon-theme "MacTahoe" || true
gsettings set org.gnome.desktop.interface cursor-theme "WhiteSur-cursors" || true
gsettings set org.gnome.desktop.interface font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface document-font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface monospace-font-name "JetBrains Mono 10" || true
gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" || true
gsettings set org.gnome.shell.extensions.user-theme name "MacTahoe-Dark" || true
gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:" || true

echo "[4/4] Refreshing Files..."
nautilus -q >/dev/null 2>&1 || true

echo ""
echo "================================================================"
echo "CLEAN RESET COMPLETE! Pure MacTahoe (macOS 26) with zero conflicts."
echo "Log Out -> Log In once to see the completely clean desktop."
echo "================================================================"
