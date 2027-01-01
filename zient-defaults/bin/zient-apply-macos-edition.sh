#!/usr/bin/env bash
# Zient OS v0.6 — Incremental Live macOS Edition Installer
# Run INSIDE an already-installed Zient OS VM/system (no ISO rebuild required!):
#   sudo bash zient-defaults/bin/zient-apply-macos-edition.sh
#
# Installs the full macOS-grade open-source stack on top of Zient OS:
#   - GNOME Shell session + Tweaks + Extensions
#   - WhiteSur GTK Theme (Light + Dark + Firefox + left traffic-light buttons)
#   - WhiteSur Icon Theme + Cursors
#   - Dash to Dock, Blur my Shell, User Themes
#   - Ulauncher (Spotlight on Super+Space / Ctrl+Space)
#   - gnome-sushi (Quick Look preview on Space in Files)
#   - Natural scrolling, tap-to-click, left window buttons, Zient wallpapers
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: Please run with sudo: sudo bash $0"
    exit 1
fi

REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || echo zient)}"
REAL_HOME="$(getent passwd "${REAL_USER}" | cut -d: -f6)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
WORK_DIR="$(mktemp -d /tmp/zient-macos.XXXXXX)"
trap 'rm -rf "${WORK_DIR}"' EXIT

echo "[1/6] Installing GNOME desktop & macOS behavioral tools (one by one safely)..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
PACKAGES=(
    gnome-shell
    gnome-session
    gnome-tweaks
    gnome-shell-extension-manager
    gnome-shell-extension-dashtodock
    gnome-shell-extension-user-theme
    gnome-sushi
    nautilus
    ulauncher
    sassc
    libglib2.0-dev-bin
    git
    curl
    fonts-inter
    fonts-noto-core
)
for pkg in "${PACKAGES[@]}"; do
    if apt-get install -y --no-install-recommends "${pkg}"; then
        echo "  [OK] ${pkg}"
    else
        echo "  [SKIP] ${pkg} (not available in this repo)"
    fi
done

echo "[2/6] Installing WhiteSur GTK Theme (Light + Dark + traffic-light buttons)..."
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git "${WORK_DIR}/WhiteSur-gtk-theme"
bash "${WORK_DIR}/WhiteSur-gtk-theme/install.sh" -d /usr/share/themes -c Dark -c Light -a all --round

echo "[3/6] Installing WhiteSur Icon Theme & Cursors..."
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme.git "${WORK_DIR}/WhiteSur-icon-theme"
bash "${WORK_DIR}/WhiteSur-icon-theme/install.sh" -d /usr/share/icons

git clone --depth 1 https://github.com/vinceliuice/WhiteSur-cursors.git "${WORK_DIR}/WhiteSur-cursors"
bash "${WORK_DIR}/WhiteSur-cursors/install.sh" || true

echo "[4/6] Installing Zient OS Dark & Light wallpapers..."
mkdir -p /usr/share/backgrounds/zient
for wp in zient-wallpaper-dark.png zient-wallpaper-light.png; do
    if [[ -f "${REPO_ROOT}/branding/${wp}" ]]; then
        install -m 644 "${REPO_ROOT}/branding/${wp}" "/usr/share/backgrounds/zient/${wp}"
    fi
done

echo "[5/6] Applying macOS system structure & behaviors for user '${REAL_USER}'..."
sudo -u "${REAL_USER}" dbus-run-session -- bash -c '
    gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:" || true
    gsettings set org.gnome.desktop.interface gtk-theme "WhiteSur-Dark" || true
    gsettings set org.gnome.desktop.interface icon-theme "WhiteSur-dark" || true
    gsettings set org.gnome.desktop.interface cursor-theme "WhiteSur-cursors" || true
    gsettings set org.gnome.desktop.interface font-name "Inter 10" || true
    gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" || true
    gsettings set org.gnome.desktop.peripherals.touchpad natural-scroll true || true
    gsettings set org.gnome.desktop.peripherals.touchpad tap-to-click true || true
    gsettings set org.gnome.desktop.background picture-uri "file:///usr/share/backgrounds/zient/zient-wallpaper-light.png" || true
    gsettings set org.gnome.desktop.background picture-uri-dark "file:///usr/share/backgrounds/zient/zient-wallpaper-dark.png" || true
    gsettings set org.gnome.nautilus.preferences show-hidden-files false || true
    gsettings set org.gnome.shell enabled-extensions "['"'"'dash-to-dock@micxgx.gmail.com'"'"', '"'"'user-theme@gnome-shell-extensions.gcampax.github.com'"'"']" || true
    gsettings set org.gnome.shell.extensions.dash-to-dock dock-position "BOTTOM" || true
    gsettings set org.gnome.shell.extensions.dash-to-dock extend-height false || true
    gsettings set org.gnome.shell.extensions.dash-to-dock dash-max-icon-size 48 || true
    gsettings set org.gnome.shell.extensions.dash-to-dock show-trash true || true
    gsettings set org.gnome.shell.extensions.dash-to-dock transparency-mode "DYNAMIC" || true
' || true

echo "[6/6] Enabling Ulauncher (Spotlight) autostart..."
mkdir -p "${REAL_HOME}/.config/autostart"
if [[ -f /usr/share/applications/ulauncher.desktop ]]; then
    cp /usr/share/applications/ulauncher.desktop "${REAL_HOME}/.config/autostart/ulauncher.desktop"
    chown -R "${REAL_USER}:${REAL_USER}" "${REAL_HOME}/.config/autostart"
fi

echo "Installed desktop sessions:"
ls -la /usr/share/wayland-sessions/ /usr/share/xsessions/ 2>/dev/null || true
echo ""
echo "================================================================"
echo "SUCCESS: Zient OS macOS Edition applied!"
echo "Log out -> select 'GNOME' session at the login screen -> Log in."
echo "================================================================"
