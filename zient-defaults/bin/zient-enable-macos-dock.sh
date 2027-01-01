#!/usr/bin/env bash
# Zient OS — Complete macOS Transformation (GNOME + WhiteSur + Liquid Glass + GTK Apps)
# Run INSIDE your active GNOME session as your normal user (NO sudo prefix!):
#   bash zient-defaults/bin/zient-enable-macos-dock.sh
set -euo pipefail

echo "[1/6] Installing GTK replacements (no COSMIC mismatch) & Liquid Glass extensions..."
sudo apt-get update -y
PKGS=(
    nautilus
    gnome-sushi
    gnome-software
    gnome-software-plugin-flatpak
    gnome-control-center
    gnome-terminal
    gnome-tweaks
    gnome-shell-extension-dashtodock
    gnome-shell-extension-blur-my-shell
    gnome-shell-extension-user-theme
    gnome-shell-extension-manager
    fonts-inter
    fonts-noto-core
)
for pkg in "${PKGS[@]}"; do
    if sudo apt-get install -y --no-install-recommends "${pkg}" >/dev/null 2>&1; then
        echo "  [OK] ${pkg}"
    else
        echo "  [SKIP] ${pkg}"
    fi
done

echo "[2/6] Hiding COSMIC apps inside GNOME session (reversible — keeps COSMIC session intact)..."
USER_APPS="${HOME}/.local/share/applications"
mkdir -p "${USER_APPS}"
COSMIC_APPS=(
    com.system76.CosmicStore.desktop
    com.system76.CosmicFiles.desktop
    com.system76.CosmicTerm.desktop
    com.system76.CosmicSettings.desktop
    com.system76.CosmicEdit.desktop
)
for app in "${COSMIC_APPS[@]}"; do
    src="/usr/share/applications/${app}"
    dst="${USER_APPS}/${app}"
    if [[ -f "${src}" ]]; then
        cp "${src}" "${dst}"
        if grep -q '^OnlyShowIn=' "${dst}"; then
            sed -i 's/^OnlyShowIn=.*/OnlyShowIn=COSMIC;/' "${dst}"
        else
            echo 'OnlyShowIn=COSMIC;' >> "${dst}"
        fi
        echo "  [HIDDEN in GNOME] ${app}"
    fi
done
update-desktop-database "${USER_APPS}" >/dev/null 2>&1 || true

echo "[3/6] Enabling Floating Glass Dock, Liquid Glass (Blur my Shell) & User Themes..."
for ext in \
    dash-to-dock@micxgx.gmail.com \
    blur-my-shell@aunetx \
    user-theme@gnome-shell-extensions.gcampax.github.com
do
    gnome-extensions enable "${ext}" 2>/dev/null || echo "  (Will activate after Log Out -> Log In: ${ext})"
done

echo "[4/6] Applying WhiteSur theme, left traffic-light buttons, icons, cursors & Zient wallpapers..."
gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:" || true
gsettings set org.gnome.desktop.interface gtk-theme "WhiteSur-Dark" || true
gsettings set org.gnome.desktop.interface icon-theme "WhiteSur-dark" || true
gsettings set org.gnome.desktop.interface cursor-theme "WhiteSur-cursors" || true
gsettings set org.gnome.desktop.interface font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface document-font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" || true
gsettings set org.gnome.shell.extensions.user-theme name "WhiteSur-Dark" || true

# Copy GTK4 theme symlinks if WhiteSur-Dark exists so Nautilus/Settings get full macOS look
if [[ -d /usr/share/themes/WhiteSur-Dark/gtk-4.0 ]]; then
    mkdir -p "${HOME}/.config/gtk-4.0"
    ln -sf /usr/share/themes/WhiteSur-Dark/gtk-4.0/gtk.css "${HOME}/.config/gtk-4.0/gtk.css" || true
    ln -sf /usr/share/themes/WhiteSur-Dark/gtk-4.0/gtk-dark.css "${HOME}/.config/gtk-4.0/gtk-dark.css" || true
    ln -sf /usr/share/themes/WhiteSur-Dark/gtk-4.0/assets "${HOME}/.config/gtk-4.0/assets" || true
fi

if [[ -f /usr/share/backgrounds/zient/zient-wallpaper-dark.png ]]; then
    gsettings set org.gnome.desktop.background picture-uri-dark "file:///usr/share/backgrounds/zient/zient-wallpaper-dark.png" || true
fi
if [[ -f /usr/share/backgrounds/zient/zient-wallpaper-light.png ]]; then
    gsettings set org.gnome.desktop.background picture-uri "file:///usr/share/backgrounds/zient/zient-wallpaper-light.png" || true
fi

echo "[5/6] Configuring macOS Dock, Liquid Glass Blur & pinned GTK apps..."
gsettings set org.gnome.shell favorite-apps "['org.gnome.Nautilus.desktop', 'firefox.desktop', 'org.gnome.Software.desktop', 'org.gnome.Settings.desktop', 'org.gnome.Terminal.desktop']" || true
gsettings set org.gnome.shell.extensions.dash-to-dock dock-position "BOTTOM" || true
gsettings set org.gnome.shell.extensions.dash-to-dock extend-height false || true
gsettings set org.gnome.shell.extensions.dash-to-dock dock-fixed true || true
gsettings set org.gnome.shell.extensions.dash-to-dock dash-max-icon-size 48 || true
gsettings set org.gnome.shell.extensions.dash-to-dock show-trash true || true
gsettings set org.gnome.shell.extensions.dash-to-dock transparency-mode "DYNAMIC" || true
gsettings set org.gnome.shell.extensions.dash-to-dock background-opacity 0.35 || true
gsettings set org.gnome.shell.extensions.dash-to-dock custom-background-color true || true
gsettings set org.gnome.shell.extensions.dash-to-dock background-color "rgb(15,23,42)" || true

gsettings set org.gnome.shell.extensions.blur-my-shell.panel blur true || true
gsettings set org.gnome.shell.extensions.blur-my-shell.dash-to-dock blur true || true
gsettings set org.gnome.shell.extensions.blur-my-shell.overview blur true || true

echo "[6/6] Applying macOS + Windows ergonomics & keyboard shortcuts..."
gsettings set org.gnome.desktop.peripherals.touchpad natural-scroll true || true
gsettings set org.gnome.desktop.peripherals.touchpad tap-to-click true || true
gsettings set org.gnome.nautilus.preferences show-hidden-files false || true
gsettings set org.gnome.desktop.input-sources sources "[('xkb', 'us'), ('xkb', 'eg')]" || true
gsettings set org.gnome.desktop.wm.keybindings switch-input-source "['<Alt>Shift_L', '<Super>space']" || true
gsettings set org.gnome.settings-daemon.plugins.media-keys home "['<Super>e']" || true
gsettings set org.gnome.settings-daemon.plugins.media-keys control-center "['<Super>i']" || true
gsettings set org.gnome.settings-daemon.plugins.media-keys screensaver "['<Super>l']" || true
gsettings set org.gnome.desktop.wm.keybindings show-desktop "['<Super>d']" || true
gsettings set org.gnome.desktop.wm.keybindings close "['<Alt>F4', '<Super>q']" || true

echo ""
echo "================================================================"
echo "DONE! Full Zient macOS transformation applied."
echo "Now Log Out -> Log In once so Dock & Liquid Glass activate cleanly."
echo "================================================================"
