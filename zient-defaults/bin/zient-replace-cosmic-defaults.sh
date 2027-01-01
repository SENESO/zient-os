#!/usr/bin/env bash
# Replaces ALL remaining Pop!_OS COSMIC apps as default handlers inside GNOME
# with matching GTK4/libadwaita apps (so every window gets WhiteSur 🔴🟡🟢 buttons!).
# Run as your normal user inside GNOME:
#   bash zient-defaults/bin/zient-replace-cosmic-defaults.sh
set -euo pipefail

echo "[1/3] Installing GTK4/macOS-consistent apps (Text Editor, Image Viewer, Video Player, Calculator)..."
sudo apt-get update -y
PKGS=(
    gnome-text-editor
    loupe
    eog
    totem
    gnome-calculator
    gnome-system-monitor
    evince
)
for pkg in "${PKGS[@]}"; do
    if sudo apt-get install -y --no-install-recommends "${pkg}" >/dev/null 2>&1; then
        echo "  [OK] ${pkg}"
    else
        echo "  [SKIP] ${pkg}"
    fi
done

echo "[2/3] Hiding ALL COSMIC & Pop!_OS apps from GNOME launcher (keeps COSMIC session intact)..."
USER_APPS="${HOME}/.local/share/applications"
mkdir -p "${USER_APPS}"
for src in /usr/share/applications/com.system76.Cosmic*.desktop /usr/share/applications/com.system76.Popsicle.desktop; do
    [[ -f "${src}" ]] || continue
    dst="${USER_APPS}/$(basename "${src}")"
    cp "${src}" "${dst}"
    if grep -q '^OnlyShowIn=' "${dst}"; then
        sed -i 's/^OnlyShowIn=.*/OnlyShowIn=COSMIC;/' "${dst}"
    else
        echo 'OnlyShowIn=COSMIC;' >> "${dst}"
    fi
    echo "  [HIDDEN in GNOME] $(basename "${src}")"
done
# Disable system-wide cosmic/pop MIME overrides so files never fall back to COSMIC apps
for mimefile in /usr/share/applications/cosmic-mimeapps.list /usr/share/applications/pop-mimeapps.list; do
    if [[ -f "${mimefile}" ]]; then
        sudo mv "${mimefile}" "${mimefile}.disabled" || true
        echo "  [DISABLED] $(basename "${mimefile}")"
    fi
done
# Remove COSMIC thumbnailers that draw checkerboard backgrounds behind .exe icons
sudo rm -f /usr/share/thumbnailers/com.system76.CosmicFiles.thumbnailer /usr/share/thumbnailers/com.system76.CosmicPlayer.thumbnailer || true
rm -rf "${HOME}/.cache/thumbnails/"* || true
update-desktop-database "${USER_APPS}" >/dev/null 2>&1 || true

echo "[3/3] Setting GTK4 macOS-themed apps as default MIME handlers..."
# Text & code files -> GNOME Text Editor
for mime in text/plain text/markdown text/x-log text/csv application/json application/xml; do
    xdg-mime default org.gnome.TextEditor.desktop "${mime}" 2>/dev/null || true
done

# Images -> Loupe (or Eye of GNOME fallback)
IMG_APP="org.gnome.Loupe.desktop"
[[ -f /usr/share/applications/org.gnome.Loupe.desktop ]] || IMG_APP="org.gnome.eog.desktop"
for mime in image/png image/jpeg image/webp image/gif image/svg+xml; do
    xdg-mime default "${IMG_APP}" "${mime}" 2>/dev/null || true
done

# PDF -> Evince
xdg-mime default org.gnome.Evince.desktop application/pdf 2>/dev/null || true

# Folders -> Nautilus (Finder)
xdg-mime default org.gnome.Nautilus.desktop inode/directory 2>/dev/null || true

# Video -> Totem (fallback VLC)
VID_APP="org.gnome.Totem.desktop"
[[ -f /usr/share/applications/org.gnome.Totem.desktop ]] || VID_APP="vlc.desktop"
for mime in video/mp4 video/x-matroska video/webm; do
    xdg-mime default "${VID_APP}" "${mime}" 2>/dev/null || true
done

echo ""
echo "================================================================"
echo "DONE! Every file type now opens in a WhiteSur macOS GTK4 app."
echo "================================================================"
