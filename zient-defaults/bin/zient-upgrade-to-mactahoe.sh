#!/usr/bin/env bash
# Zient OS — Upgrade from WhiteSur to MacTahoe (macOS 26 Tahoe / Liquid Glass)
# Installs vinceliuice/MacTahoe-gtk-theme + MacTahoe-icon-theme + Zient Tahoe CSS overlays.
# Run as your normal user (it calls sudo only when needed):
#   bash zient-defaults/bin/zient-upgrade-to-mactahoe.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
WORK_DIR="$(mktemp -d /tmp/zient-mactahoe.XXXXXX)"
trap 'rm -rf "${WORK_DIR}"' EXIT

echo "[1/5] Downloading & installing MacTahoe-gtk-theme (macOS 26 Tahoe)..."
git clone --depth 1 https://github.com/vinceliuice/MacTahoe-gtk-theme.git "${WORK_DIR}/MacTahoe-gtk-theme"
sudo bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -d /usr/share/themes -c Dark -c Light || \
    sudo bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -d /usr/share/themes

# Clean GTK4/libadwaita user install (so MacTahoe controls GTK4 apps natively)
rm -rf "${HOME}/.config/gtk-4.0"
bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -l -c Dark || true

echo "[2/5] Downloading & installing MacTahoe-icon-theme (macOS 26 Liquid Glass icons)..."
git clone --depth 1 https://github.com/vinceliuice/MacTahoe-icon-theme.git "${WORK_DIR}/MacTahoe-icon-theme"
sudo bash "${WORK_DIR}/MacTahoe-icon-theme/install.sh" -d /usr/share/icons || \
    sudo bash "${WORK_DIR}/MacTahoe-icon-theme/install.sh"

echo "[3/5] Layering Zient Tahoe CSS overlays (traffic lights, clean .exe icons, Liquid Glass)..."
mkdir -p "${HOME}/.config/gtk-4.0"
install -m 644 "${REPO_ROOT}/zient-theme/zient-macos-gtk4.css" "${HOME}/.config/gtk-4.0/zient-macos-gtk4.css"
touch "${HOME}/.config/gtk-4.0/gtk.css"
if ! grep -q "zient-macos-gtk4.css" "${HOME}/.config/gtk-4.0/gtk.css"; then
    printf '\n@import url("zient-macos-gtk4.css");\n' >> "${HOME}/.config/gtk-4.0/gtk.css"
fi

SHELL_CSS="/usr/share/themes/MacTahoe-Dark/gnome-shell/gnome-shell.css"
if [[ -f "${SHELL_CSS}" ]]; then
    # Remove any previous Zient overlay block so upgrades apply cleanly (no stale rules!)
    sudo sed -i '/\/\* Zient OS — macOS Tahoe/,$d' "${SHELL_CSS}"
    sudo bash -c "cat '${REPO_ROOT}/zient-theme/zient-macos-shell.css' >> '${SHELL_CSS}'"
    echo "  [OK] Applied fresh Liquid Glass Shell overlay to ${SHELL_CSS}"
fi

echo "[4/5] Activating MacTahoe-Dark theme & icon pack..."
gsettings set org.gnome.desktop.interface gtk-theme "MacTahoe-Dark" || true
gsettings set org.gnome.desktop.interface icon-theme "MacTahoe-dark" || \
    gsettings set org.gnome.desktop.interface icon-theme "MacTahoe" || true
gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" || true
gsettings set org.gnome.shell.extensions.user-theme name "MacTahoe-Dark" || true
gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:" || true

echo "[5/5] Refreshing Files (Nautilus)..."
nautilus -q >/dev/null 2>&1 || true

echo ""
echo "================================================================"
echo "DONE! Upgraded Zient OS to MacTahoe (macOS 26 Tahoe)!"
echo "Log Out -> Log In once for the full Liquid Glass experience."
echo "================================================================"
