#!/usr/bin/env bash
# Zient OS — Finalize Identity (Steps 2 + 3 + 4):
#   - Hostname: pop-os -> zient-os + About System -> Zient OS 26.04 LTS (Astra)
#   - Plymouth boot splash logo -> zient-logo.png
#   - Install Zient Bridge, Zient Control Center & Zient Store catalog into system
#   - Add Zient Control Center & Zient Bridge to the macOS Dock
# Usage: sudo bash zient-defaults/bin/zient-finalize-identity.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: Please run with sudo: sudo bash $0"
    exit 1
fi

REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || echo zient)}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

echo "[1/4] Updating hostname & OS identity (pop-os -> zient-os)..."
if command -v hostnamectl >/dev/null 2>&1; then
    hostnamectl set-hostname zient-os || true
fi
if [[ -f /etc/hosts ]]; then
    sed -i 's/\bpop-os\b/zient-os/g' /etc/hosts || true
fi
if [[ -f "${REPO_ROOT}/branding/os-release.installed" ]]; then
    install -m 644 "${REPO_ROOT}/branding/os-release.installed" /etc/os-release
fi
if [[ -f "${REPO_ROOT}/branding/lsb-release" ]]; then
    install -m 644 "${REPO_ROOT}/branding/lsb-release" /etc/lsb-release
fi

echo "[2/4] Updating Plymouth boot splash, About logo & Zient wallpapers..."
if [[ -f "${REPO_ROOT}/branding/zient-logo.png" ]]; then
    install -m 644 "${REPO_ROOT}/branding/zient-logo.png" /usr/share/pixmaps/zient-logo.png
    # Replace Ubuntu hardcoded About logos with Zient SVG + PNG assets
    install -m 644 "${REPO_ROOT}/branding/zient-logo.png" /usr/share/pixmaps/ubuntu-logo-text-dark.png
    install -m 644 "${REPO_ROOT}/branding/zient-logo.png" /usr/share/pixmaps/ubuntu-logo-text.png
    if [[ -f "${REPO_ROOT}/branding/zient-logo-text-dark.svg" ]]; then
        install -m 644 "${REPO_ROOT}/branding/zient-logo-text-dark.svg" /usr/share/pixmaps/ubuntu-logo-text-dark.svg
        install -m 644 "${REPO_ROOT}/branding/zient-logo-text-dark.svg" /usr/share/pixmaps/ubuntu-logo.svg
    fi
    if [[ -f "${REPO_ROOT}/branding/zient-logo-text.svg" ]]; then
        install -m 644 "${REPO_ROOT}/branding/zient-logo-text.svg" /usr/share/pixmaps/ubuntu-logo-text.svg
    fi
    mkdir -p /usr/share/icons/hicolor/256x256/apps /usr/share/icons/hicolor/128x128/apps
    install -m 644 "${REPO_ROOT}/branding/zient-logo.png" /usr/share/icons/hicolor/256x256/apps/zient-logo.png
    install -m 644 "${REPO_ROOT}/branding/zient-logo.png" /usr/share/icons/hicolor/256x256/apps/distributor-logo.png
    if [[ -f "${REPO_ROOT}/branding/zient-icon.png" ]]; then
        install -m 644 "${REPO_ROOT}/branding/zient-icon.png" /usr/share/icons/hicolor/128x128/apps/zient-logo.png
    fi
    if [[ -d /usr/share/plymouth/themes ]]; then
        find /usr/share/plymouth/themes -type f \( -name '*logo*.png' -o -name '*watermark*.png' \) \
            -exec cp "${REPO_ROOT}/branding/zient-logo.png" {} \; || true
    fi
    gtk-update-icon-cache -f /usr/share/icons/hicolor >/dev/null 2>&1 || true
fi
mkdir -p /usr/share/backgrounds/zient
for wp in zient-wallpaper-dark.png zient-wallpaper-light.png; do
    if [[ -f "${REPO_ROOT}/branding/${wp}" ]]; then
        install -m 644 "${REPO_ROOT}/branding/${wp}" "/usr/share/backgrounds/zient/${wp}"
    fi
done
if command -v update-initramfs >/dev/null 2>&1; then
    update-initramfs -u || true
fi

echo "[3/4] Installing Zient Bridge, Control Center, Spotlight, Welcome, Island & Store Catalog..."
mkdir -p /opt/zient-bridge /opt/zient-center /opt/zient-spotlight /opt/zient-island /opt/zient-store
cp -r "${REPO_ROOT}/zient-bridge/zient_bridge" /opt/zient-bridge/
cp -r "${REPO_ROOT}/zient-bridge/data" /opt/zient-bridge/
cp -r "${REPO_ROOT}/zient-center/zient_center" /opt/zient-center/
cp -r "${REPO_ROOT}/zient-spotlight/zient_spotlight" /opt/zient-spotlight/
cp -r "${REPO_ROOT}/zient-island/zient_island" /opt/zient-island/
cp -r "${REPO_ROOT}/zient-store/"* /opt/zient-store/

cat >/usr/local/bin/zient-bridge <<'EOF'
#!/usr/bin/env bash
PYTHONPATH=/opt/zient-bridge exec python3 -m zient_bridge.cli "$@"
EOF
chmod +x /usr/local/bin/zient-bridge

cat >/usr/local/bin/zient-bridge-gui <<'EOF'
#!/usr/bin/env bash
PYTHONPATH=/opt/zient-bridge exec python3 -m zient_bridge.gui "$@"
EOF
chmod +x /usr/local/bin/zient-bridge-gui

cat >/usr/local/bin/zient-bridge-auto <<'EOF'
#!/usr/bin/env bash
PYTHONPATH=/opt/zient-bridge exec python3 -m zient_bridge.auto_launch "$@"
EOF
chmod +x /usr/local/bin/zient-bridge-auto

cat >/usr/local/bin/zient-center <<'EOF'
#!/usr/bin/env bash
PYTHONPATH=/opt/zient-center exec python3 -m zient_center.app "$@"
EOF
chmod +x /usr/local/bin/zient-center

cat >/usr/local/bin/zient-welcome <<'EOF'
#!/usr/bin/env bash
PYTHONPATH=/opt/zient-center exec python3 -m zient_center.welcome_wizard "$@"
EOF
chmod +x /usr/local/bin/zient-welcome

cat >/usr/local/bin/zient-spotlight <<'EOF'
#!/usr/bin/env bash
PYTHONPATH=/opt/zient-spotlight exec python3 -m zient_spotlight.app "$@"
EOF
chmod +x /usr/local/bin/zient-spotlight

cat >/usr/local/bin/zient-island <<'EOF'
#!/usr/bin/env bash
PYTHONPATH=/opt/zient-island exec python3 -m zient_island.app "$@"
EOF
chmod +x /usr/local/bin/zient-island

install -m 644 "${REPO_ROOT}/zient-bridge/data/zient-bridge.desktop" /usr/share/applications/zient-bridge.desktop
install -m 644 "${REPO_ROOT}/zient-defaults/desktop/zient-control-center.desktop" /usr/share/applications/zient-control-center.desktop
install -m 644 "${REPO_ROOT}/zient-defaults/desktop/zient-store.desktop" /usr/share/applications/zient-store.desktop
install -m 644 "${REPO_ROOT}/zient-defaults/desktop/zient-spotlight.desktop" /usr/share/applications/zient-spotlight.desktop
install -m 644 "${REPO_ROOT}/zient-defaults/desktop/zient-welcome.desktop" /usr/share/applications/zient-welcome.desktop
install -m 644 "${REPO_ROOT}/zient-defaults/desktop/zient-island.desktop" /usr/share/applications/zient-island.desktop
install -m 644 "${REPO_ROOT}/zient-bridge/data/zient-bridge-mime.xml" /usr/share/mime/packages/zient-bridge-mime.xml
if command -v apt-get >/dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends icoutils >/dev/null 2>&1 || true
fi
if [[ -f "${REPO_ROOT}/zient-defaults/bin/zient-exe-thumbnailer" ]]; then
    install -m 755 "${REPO_ROOT}/zient-defaults/bin/zient-exe-thumbnailer" /usr/local/bin/zient-exe-thumbnailer
    mkdir -p /usr/share/thumbnailers
    install -m 644 "${REPO_ROOT}/zient-bridge/data/zient-exe.thumbnailer" /usr/share/thumbnailers/zient-exe.thumbnailer
fi
if [[ -f "${REPO_ROOT}/zient-defaults/bin/zient-win-open" ]]; then
    install -m 755 "${REPO_ROOT}/zient-defaults/bin/zient-win-open" /usr/local/bin/zient-win-open
fi
if [[ -f "${REPO_ROOT}/zient-defaults/bin/zient-theme-switch" ]]; then
    install -m 755 "${REPO_ROOT}/zient-defaults/bin/zient-theme-switch" /usr/local/bin/zient-theme-switch
fi
update-mime-database /usr/share/mime >/dev/null 2>&1 || true
update-desktop-database /usr/share/applications >/dev/null 2>&1 || true

echo "[4/4] Pinning Zient apps to the Dock & binding .exe/.msi to Zient Bridge for '${REAL_USER}'..."
USER_ID="$(id -u "${REAL_USER}" 2>/dev/null || echo 1000)"
sudo -u "${REAL_USER}" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_ID}/bus" bash -c '
    for mime in \
        application/x-ms-dos-executable \
        application/vnd.microsoft.portable-executable \
        application/x-dosexec \
        application/x-msdownload \
        application/x-msi \
        application/x-ms-ne-executable
    do
        xdg-mime default zient-bridge.desktop "${mime}" 2>/dev/null || true
    done
    gsettings set org.gnome.shell favorite-apps \
        "['"'"'org.gnome.Nautilus.desktop'"'"', '"'"'firefox.desktop'"'"', '"'"'org.gnome.Software.desktop'"'"', '"'"'zient-control-center.desktop'"'"', '"'"'zient-bridge.desktop'"'"', '"'"'org.gnome.Settings.desktop'"'"', '"'"'org.gnome.Terminal.desktop'"'"']" || true
' || true

echo ""
echo "================================================================"
echo "SUCCESS! Identity finalized: Zient OS 26.04 LTS (Astra)"
echo "Restart once (or open a new Terminal) to see 'eso@zient-os'!"
echo "================================================================"
