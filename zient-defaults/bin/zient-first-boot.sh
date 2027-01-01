#!/usr/bin/env bash
# Runs once on first boot of Zient OS to configure Flathub, Arabic/English readiness,
# dual-boot GRUB awareness, and an initial Timeshift restore point when available.
set -euo pipefail

MARKER="/var/lib/zient/first-boot.done"
mkdir -p /var/lib/zient

if [[ -f "$MARKER" ]]; then
    exit 0
fi

echo "[Zient First Boot] Applying final Zient OS identity..."
if [[ -f /etc/zient-os-release ]]; then
    install -m 644 /etc/zient-os-release /etc/os-release
fi

echo "[Zient First Boot] Adding Flathub repository..."
if command -v flatpak >/dev/null 2>&1; then
    flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo || true
fi

echo "[Zient First Boot] Refreshing font cache (Arabic + Latin)..."
if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f || true
fi

echo "[Zient First Boot] Checking Windows Dual Boot..."
if command -v zient-detect-windows-dualboot >/dev/null 2>&1; then
    WIN_STATUS="$(zient-detect-windows-dualboot || true)"
    echo "$WIN_STATUS" > /var/lib/zient/windows-dualboot.status
    if [[ "$WIN_STATUS" == WINDOWS_FOUND=* && "$WIN_STATUS" != "WINDOWS_FOUND=NONE" ]]; then
        command -v update-grub >/dev/null 2>&1 && update-grub || true
    fi
fi

echo "[Zient First Boot] Creating initial system snapshot if Timeshift is configured..."
if command -v timeshift >/dev/null 2>&1 && [[ -f /etc/timeshift/timeshift.json ]]; then
    timeshift --create --comments "Zient OS Fresh Install" --tags O || true
fi

date -u +"%Y-%m-%dT%H:%M:%SZ" > "$MARKER"
echo "[Zient First Boot] Completed."
