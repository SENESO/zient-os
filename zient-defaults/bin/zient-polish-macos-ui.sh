#!/usr/bin/env bash
# Zient OS v0.7 — macOS Visual Polish Pack
# Run INSIDE your active GNOME session (as your normal user, NO sudo prefix!):
#   bash zient-defaults/bin/zient-polish-macos-ui.sh
#
# Finishes the visual feel: crisp Inter/Arabic/Emoji/Mono fonts & RGBA rendering,
# refined Liquid Glass blur, Dock indicator dots & click actions, macOS top bar
# (12h clock + weekday + battery %), centered new windows, hot corners & animations.
set -euo pipefail

echo "[1/5] Installing crisp typography (Inter, IBM Plex, Cairo, Noto Arabic, Emoji, JetBrains Mono) & Continuity tools..."
sudo apt-get update -y
PKGS=(
    fonts-inter
    fonts-ibm-plex
    fonts-noto-core
    fonts-noto-color-emoji
    fonts-jetbrains-mono
    gnome-shell-extension-appindicator
    gnome-shell-extension-gsconnect
)
for pkg in "${PKGS[@]}"; do
    if sudo apt-get install -y --no-install-recommends "${pkg}" >/dev/null 2>&1; then
        echo "  [OK] ${pkg}"
    else
        echo "  [SKIP] ${pkg}"
    fi
done
fc-cache -f >/dev/null 2>&1 || true

echo "[2/5] Applying macOS-grade font rendering, typography & clean .exe icon CSS..."
mkdir -p "${HOME}/.config/gtk-4.0"
GTK4_CSS="${HOME}/.config/gtk-4.0/gtk.css"
touch "${GTK4_CSS}"
if ! grep -q "zient-clean-thumbnails" "${GTK4_CSS}"; then
    printf '\n/* zient-clean-thumbnails */\n.thumbnail, .icon-dropshadow, .nautilus-grid-cell picture { background: none; background-image: none; border: none; box-shadow: none; outline: none; }\n' >> "${GTK4_CSS}"
fi
gsettings set org.gnome.desktop.interface font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface document-font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface monospace-font-name "JetBrains Mono 10" || true
gsettings set org.gnome.desktop.interface font-antialiasing "rgba" || true
gsettings set org.gnome.desktop.interface font-hinting "slight" || true
gsettings set org.gnome.desktop.interface text-scaling-factor 1.0 || true
gsettings set org.gnome.desktop.interface enable-animations true || true

echo "[3/5] Refining Top Menu Bar (12h clock, weekday, battery %, hot corners)..."
gsettings set org.gnome.desktop.interface clock-format "12h" || true
gsettings set org.gnome.desktop.interface clock-show-weekday true || true
gsettings set org.gnome.desktop.interface clock-show-date true || true
gsettings set org.gnome.desktop.interface show-battery-percentage true || true
gsettings set org.gnome.desktop.interface enable-hot-corners true || true
gsettings set org.gnome.mutter center-new-windows true || true
gsettings set org.gnome.mutter edge-tiling true || true
gsettings set org.gnome.mutter dynamic-workspaces true || true

ext_set() {
    local uuid="$1" schema="$2" key="$3" val="$4"
    local sdir=""
    for candidate in \
        "${HOME}/.local/share/gnome-shell/extensions/${uuid}/schemas" \
        "/usr/share/gnome-shell/extensions/${uuid}/schemas"
    do
        if [[ -d "${candidate}" ]]; then
            sdir="${candidate}"
            break
        fi
    done
    if [[ -n "${sdir}" ]]; then
        gsettings --schemadir "${sdir}" set "${schema}" "${key}" "${val}" || true
    elif command -v dconf >/dev/null 2>&1; then
        local dpath="/$(echo "${schema}" | tr '.' '/')/${key}"
        dconf write "${dpath}" "${val}" || true
    fi
}

echo "[4/5] Polishing Floating Glass Dock physics & running indicator dots..."
DTD="dash-to-dock@micxgx.gmail.com"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock dock-position "'BOTTOM'"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock extend-height "false"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock dash-max-icon-size "48"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock icon-size-fixed "true"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock show-trash "true"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock show-mounts "true"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock running-indicator-style "'DOTS'"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock click-action "'focus-minimize-or-previews'"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock transparency-mode "'FIXED'"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock background-opacity "0.30"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock custom-background-color "true"
ext_set "${DTD}" org.gnome.shell.extensions.dash-to-dock background-color "'rgb(15,23,42)'"

echo "[5/5] Refining Clear Liquid Glass blur (Blur my Shell)..."
BMS="blur-my-shell@aunetx"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.panel blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.panel sigma "40"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.panel brightness "0.78"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.dash-to-dock blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.dash-to-dock sigma "45"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.dash-to-dock brightness "0.72"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.overview blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.lockscreen blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.applications blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.applications sigma "45"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.applications opacity "215"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.applications dynamic-opacity "true"

echo ""
echo "Enabling system extensions (if installed)..."
for ext in appindicatorsupport@rgcjonas.gmail.com gsconnect@andyholmes.github.io; do
    gnome-extensions enable "${ext}" 2>/dev/null || true
done

echo ""
echo "================================================================"
echo "DONE! Zient OS Visual Polish Pack (v0.8) applied."
echo ""
echo "Optional signature macOS animations via Extension Manager (1 click each):"
echo "  1. Compiz alike magic lamp effect  (Genie minimize animation)"
echo "  2. Logo Menu                       (Zient menu in top-left like Apple menu)"
echo "  3. Just Perfection                 (Fine-tune top bar & animations)"
echo "  4. Clipboard Indicator             (Clipboard history in top bar)"
echo "================================================================"
