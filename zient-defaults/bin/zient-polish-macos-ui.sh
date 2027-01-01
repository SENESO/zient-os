#!/usr/bin/env bash
# Zient OS v0.7 — macOS Visual Polish Pack
# Run INSIDE your active GNOME session (as your normal user, NO sudo prefix!):
#   bash zient-defaults/bin/zient-polish-macos-ui.sh
#
# Finishes the visual feel: crisp Inter/Arabic/Emoji/Mono fonts & RGBA rendering,
# refined Liquid Glass blur, Dock indicator dots & click actions, macOS top bar
# (12h clock + weekday + battery %), centered new windows, hot corners & animations.
set -euo pipefail

echo "[1/5] Installing crisp typography (Inter, Noto Arabic, Emoji, JetBrains Mono)..."
sudo apt-get update -y
for pkg in fonts-inter fonts-noto-core fonts-noto-color-emoji fonts-jetbrains-mono; do
    sudo apt-get install -y --no-install-recommends "${pkg}" >/dev/null 2>&1 || true
done
fc-cache -f >/dev/null 2>&1 || true

echo "[2/5] Applying macOS-grade font rendering & typography..."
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

echo "[5/5] Refining Liquid Glass blur (Blur my Shell)..."
BMS="blur-my-shell@aunetx"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.panel blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.panel sigma "30"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.panel brightness "0.72"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.dash-to-dock blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.dash-to-dock sigma "35"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.dash-to-dock brightness "0.65"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.overview blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.lockscreen blur "true"
ext_set "${BMS}" org.gnome.shell.extensions.blur-my-shell.applications blur "true"

echo ""
echo "================================================================"
echo "DONE! Zient OS Visual Polish Pack (v0.7) applied."
echo "================================================================"
