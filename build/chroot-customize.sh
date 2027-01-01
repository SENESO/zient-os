#!/usr/bin/env bash
# Runs INSIDE the Zient OS squashfs chroot to apply branding, packages, Zient Bridge,
# Calamares installer config, and zero-terminal defaults.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
ZIENT_SRC="/tmp/zient-src"

echo "[Zient] Updating APT metadata..."
apt-get update -y

echo "[Zient] Installing curated Zient OS packages..."
if [[ -f "${ZIENT_SRC}/build/packages.txt" ]]; then
    while IFS= read -r pkg; do
        [[ -z "$pkg" || "$pkg" =~ ^[[:space:]]*# ]] && continue
        apt-get install -y --no-install-recommends "$pkg" || echo "[Zient] WARN: Skipping unavailable package: $pkg"
    done < "${ZIENT_SRC}/build/packages.txt"
fi

echo "[Zient] Applying Zient OS branding..."
# Keep distinst-compatible NAME/VERSION_ID during live install; first-boot applies full Zient identity
install -m 644 "${ZIENT_SRC}/branding/os-release" /etc/os-release
install -m 644 "${ZIENT_SRC}/branding/os-release.installed" /etc/zient-os-release
install -m 644 "${ZIENT_SRC}/branding/lsb-release" /etc/lsb-release
if [[ -f "${ZIENT_SRC}/branding/zient-logo.png" && -d /usr/share/plymouth/themes ]]; then
    find /usr/share/plymouth/themes -type f \( -name '*logo*.png' -o -name '*watermark*.png' \) -exec cp "${ZIENT_SRC}/branding/zient-logo.png" {} \; || true
fi
mkdir -p /usr/share/backgrounds/zient
for wp in zient-wallpaper-dark.png zient-wallpaper-light.png; do
    if [[ -f "${ZIENT_SRC}/branding/${wp}" ]]; then
        install -m 644 "${ZIENT_SRC}/branding/${wp}" "/usr/share/backgrounds/zient/${wp}"
    fi
done

echo "[Zient] Installing Zient Bridge (.exe / .msi compatibility layer)..."
mkdir -p /opt/zient-bridge
cp -r "${ZIENT_SRC}/zient-bridge/zient_bridge" /opt/zient-bridge/
cp -r "${ZIENT_SRC}/zient-bridge/data" /opt/zient-bridge/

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
install -m 755 "${ZIENT_SRC}/zient-defaults/bin/zient-win-open" /usr/local/bin/zient-win-open

install -m 644 "${ZIENT_SRC}/zient-bridge/data/zient-bridge.desktop" /usr/share/applications/zient-bridge.desktop
install -m 644 "${ZIENT_SRC}/zient-bridge/data/zient-bridge-mime.xml" /usr/share/mime/packages/zient-bridge-mime.xml
update-mime-database /usr/share/mime || true
update-desktop-database /usr/share/applications || true

echo "[Zient] Installing Zient Control Center & Store Catalog..."
mkdir -p /opt/zient-center /opt/zient-store
cp -r "${ZIENT_SRC}/zient-center/zient_center" /opt/zient-center/
cp -r "${ZIENT_SRC}/zient-store/"* /opt/zient-store/

cat >/usr/local/bin/zient-center <<'EOF'
#!/usr/bin/env bash
PYTHONPATH=/opt/zient-center exec python3 -m zient_center.app "$@"
EOF
chmod +x /usr/local/bin/zient-center

echo "[Zient] Installing Zient Setup (Calamares + Dual Boot config)..."
mkdir -p /etc/calamares/modules /etc/calamares/branding/zient
cp -r "${ZIENT_SRC}/zient-setup/settings.conf" /etc/calamares/settings.conf
cp -r "${ZIENT_SRC}/zient-setup/modules/"*.conf /etc/calamares/modules/
cp "${ZIENT_SRC}/branding/branding.desc" /etc/calamares/branding/zient/
cp "${ZIENT_SRC}/branding/stylesheet.qss" /etc/calamares/branding/zient/
cp "${ZIENT_SRC}/branding/show.qml" /etc/calamares/branding/zient/
if [[ -f "${ZIENT_SRC}/branding/zient-logo.png" ]]; then
    cp "${ZIENT_SRC}/branding/"*.png /etc/calamares/branding/zient/
fi
install -m 755 "${ZIENT_SRC}/zient-setup/scripts/detect-windows-dualboot.sh" /usr/local/bin/zient-detect-windows-dualboot

echo "[Zient] Installing Zient defaults & First-Boot service..."
install -m 755 "${ZIENT_SRC}/zient-defaults/bin/zient-first-boot.sh" /usr/local/bin/zient-first-boot
install -m 755 "${ZIENT_SRC}/zient-defaults/bin/zient-restore" /usr/local/bin/zient-restore
install -m 755 "${ZIENT_SRC}/zient-defaults/bin/zient-update" /usr/local/bin/zient-update
install -m 644 "${ZIENT_SRC}/zient-defaults/systemd/zient-first-boot.service" /etc/systemd/system/zient-first-boot.service
install -m 644 "${ZIENT_SRC}/zient-defaults/desktop/"*.desktop /usr/share/applications/
mkdir -p /etc/default/grub.d
install -m 644 "${ZIENT_SRC}/zient-defaults/grub/99-zient-dualboot.cfg" /etc/default/grub.d/99-zient-dualboot.cfg
install -m 644 "${ZIENT_SRC}/build/flatpaks.txt" /etc/zient-flatpaks.txt
mkdir -p /etc/zient-ux
install -m 644 "${ZIENT_SRC}/zient-defaults/cosmic/shortcuts.json" /etc/zient-ux/shortcuts.json
install -m 644 "${ZIENT_SRC}/zient-defaults/cosmic/desktop-preset.json" /etc/zient-ux/desktop-preset.json
systemctl enable zient-first-boot.service || true

echo "[Zient] Cleaning temporary caches..."
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/zient-src

echo "[Zient] Chroot customization completed successfully."
