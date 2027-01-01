#!/usr/bin/env bash
# Safely installs WhiteSur GTK4/libadwaita (-l) AND layers Zient's permanent
# pure-CSS macOS override on top (unbreakable traffic-light dots + zero-border icons).
# Run as your normal user (NO sudo!):
#   bash zient-defaults/bin/zient-install-theme-overlay.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
GTK4_DIR="${HOME}/.config/gtk-4.0"
OVERLAY_SRC="${REPO_ROOT}/zient-theme/zient-macos-gtk4.css"
OVERLAY_DST="${GTK4_DIR}/zient-macos-gtk4.css"

echo "[1/3] Resetting ~/.config/gtk-4.0 and applying WhiteSur base cleanly..."
rm -rf "${GTK4_DIR}"
if [[ -f "${HOME}/WhiteSur-gtk-theme/install.sh" ]]; then
    bash "${HOME}/WhiteSur-gtk-theme/install.sh" -l -c Dark
else
    mkdir -p "${GTK4_DIR}"
fi

echo "[2/3] Installing Zient macOS GTK4 CSS overlay..."
mkdir -p "${GTK4_DIR}"
install -m 644 "${OVERLAY_SRC}" "${OVERLAY_DST}"
touch "${GTK4_DIR}/gtk.css"
if ! grep -q "zient-macos-gtk4.css" "${GTK4_DIR}/gtk.css"; then
    printf '\n@import url("zient-macos-gtk4.css");\n' >> "${GTK4_DIR}/gtk.css"
fi

echo "[3/3] Refreshing Files (Nautilus)..."
nautilus -q >/dev/null 2>&1 || true

echo ""
echo "================================================================"
echo "DONE! Unbreakable pure-CSS macOS traffic lights & clean icons active."
echo "================================================================"
