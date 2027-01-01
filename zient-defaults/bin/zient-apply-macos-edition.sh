#!/usr/bin/env bash
# Zient OS v0.6 — Permanent Default macOS Edition Installer
# Bakes every battle-tested fix into Zient OS:
#   - GNOME session set as default login session
#   - WhiteSur GTK3/GTK4/libadwaita (-l) Dark & Light + Firefox (-f)
#   - WhiteSur Icon Theme & WhiteSur-cursors (installed system-wide)
#   - Dash to Dock (Floating Glass Dock) + Blur my Shell (Liquid Glass) + User Themes
#   - Clean GTK replacements (Nautilus/Finder, Sushi/Quick Look, Software, Settings, Terminal)
#   - COSMIC apps hidden inside GNOME (keeps COSMIC session intact as optional fallback)
#   - Zient original Dark/Light wallpapers + EN/AR Alt+Shift + 75-shortcut foundation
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

echo "[1/7] Installing GNOME desktop, GTK replacements & Liquid Glass extensions..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
PACKAGES=(
    gnome-shell
    gnome-session
    gnome-tweaks
    gnome-shell-extension-manager
    gnome-shell-extension-dashtodock
    gnome-shell-extension-blur-my-shell
    gnome-shell-extension-user-theme
    gnome-sushi
    nautilus
    gnome-software
    gnome-software-plugin-flatpak
    gnome-control-center
    gnome-terminal
    ulauncher
    sassc
    libglib2.0-dev-bin
    git
    curl
    fonts-inter
    fonts-noto-core
)
for pkg in "${PACKAGES[@]}"; do
    if apt-get install -y --no-install-recommends "${pkg}" >/dev/null 2>&1; then
        echo "  [OK] ${pkg}"
    else
        echo "  [SKIP] ${pkg}"
    fi
done

echo "[2/7] Installing WhiteSur GTK Theme (system-wide + user GTK4/libadwaita + Firefox)..."
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git "${WORK_DIR}/WhiteSur-gtk-theme"
bash "${WORK_DIR}/WhiteSur-gtk-theme/install.sh" -d /usr/share/themes -c Dark -c Light -a all --round
# Apply libadwaita/GTK4 traffic-light theme cleanly for REAL_USER (never root!)
rm -rf "${REAL_HOME}/.config/gtk-4.0"
sudo -u "${REAL_USER}" bash "${WORK_DIR}/WhiteSur-gtk-theme/install.sh" -l -c Dark -c Light || true
sudo -u "${REAL_USER}" bash "${WORK_DIR}/WhiteSur-gtk-theme/tweaks.sh" -f || true

echo "[3/7] Installing WhiteSur Icon Theme & Cursors system-wide..."
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme.git "${WORK_DIR}/WhiteSur-icon-theme"
bash "${WORK_DIR}/WhiteSur-icon-theme/install.sh" -d /usr/share/icons

git clone --depth 1 https://github.com/vinceliuice/WhiteSur-cursors.git "${WORK_DIR}/WhiteSur-cursors"
if [[ -d "${WORK_DIR}/WhiteSur-cursors/dist" ]]; then
    cp -r "${WORK_DIR}/WhiteSur-cursors/dist" /usr/share/icons/WhiteSur-cursors
fi

echo "[4/7] Installing Zient OS Dark & Light wallpapers..."
mkdir -p /usr/share/backgrounds/zient
for wp in zient-wallpaper-dark.png zient-wallpaper-light.png; do
    if [[ -f "${REPO_ROOT}/branding/${wp}" ]]; then
        install -m 644 "${REPO_ROOT}/branding/${wp}" "/usr/share/backgrounds/zient/${wp}"
    fi
done

echo "[5/7] Setting GNOME (Zient macOS Edition) as default login session..."
mkdir -p /var/lib/AccountsService/users
ACCOUNTS_FILE="/var/lib/AccountsService/users/${REAL_USER}"
if [[ -f "${ACCOUNTS_FILE}" ]]; then
    if grep -q '^Session=' "${ACCOUNTS_FILE}"; then
        sed -i 's/^Session=.*/Session=gnome/' "${ACCOUNTS_FILE}"
    else
        printf '\n[User]\nSession=gnome\n' >> "${ACCOUNTS_FILE}"
    fi
else
    printf '[User]\nSession=gnome\nXSession=gnome\n' > "${ACCOUNTS_FILE}"
fi

echo "[6/7] Hiding COSMIC apps inside GNOME & applying Dock / Liquid Glass / Shortcuts..."
sudo -u "${REAL_USER}" bash "${SCRIPT_DIR}/zient-enable-macos-dock.sh" || true

echo "[7/7] Enabling Ulauncher (Spotlight) autostart..."
mkdir -p "${REAL_HOME}/.config/autostart"
if [[ -f /usr/share/applications/ulauncher.desktop ]]; then
    cp /usr/share/applications/ulauncher.desktop "${REAL_HOME}/.config/autostart/ulauncher.desktop"
    chown -R "${REAL_USER}:${REAL_USER}" "${REAL_HOME}/.config/autostart"
fi

echo ""
echo "================================================================"
echo "SUCCESS: Zient OS macOS Edition is now the permanent default!"
echo "================================================================"
