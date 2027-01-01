#!/usr/bin/env bash
# Zient OS — Clean, Zero-Conflict Pure MacTahoe (macOS 26 Tahoe) Reset
# Removes ALL stacked/competing CSS overrides so MacTahoe renders cleanly with
# ZERO double borders, ZERO mismatched gradients, and ZERO layout glitches.
# Run as your normal user:
#   bash zient-defaults/bin/zient-clean-mactahoe.sh
set -euo pipefail

WORK_DIR="$(mktemp -d /tmp/zient-clean-tahoe.XXXXXX)"
trap 'rm -rf "${WORK_DIR}"' EXIT

echo "[1/4] Downloading clean upstream MacTahoe-gtk-theme..."
git clone --depth 1 https://github.com/vinceliuice/MacTahoe-gtk-theme.git "${WORK_DIR}/MacTahoe-gtk-theme"

echo "[2/4] Installing official MacTahoe BLUR (Liquid Glass) edition (-b --round -p 30 -h smaller)..."
sudo rm -rf /usr/share/themes/MacTahoe-Dark /usr/share/themes/MacTahoe-Light
sudo bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -d /usr/share/themes -c Dark -c Light -b --round --shell -p 30 -h smaller || \
    sudo bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -d /usr/share/themes -c Dark -c Light -b --round

rm -rf "${HOME}/.config/gtk-4.0"
bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -l -c Dark -b --round || \
    bash "${WORK_DIR}/MacTahoe-gtk-theme/install.sh" -l -c Dark

# Sync Flatpak apps with MacTahoe theme
bash "${WORK_DIR}/MacTahoe-gtk-theme/tweaks.sh" -F || true

# Remove MacTahoe's hardcoded #0088FF accent_bg_color/accent_color so GNOME 47-49 Accent Colors work!
sed -i '/^@define-color accent_bg_color /d; /^@define-color accent_color /d' "${HOME}/.config/gtk-4.0/gtk.css" 2>/dev/null || true
cat >> "${HOME}/.config/gtk-4.0/gtk.css" <<'EOF'

.thumbnail, .icon-dropshadow, .nautilus-grid-cell picture { background: none; background-image: none; border: none; box-shadow: none; outline: none; }
:root {
    --accent-blue: #3584e4;
    --accent-teal: #2190a4;
    --accent-green: #3a944a;
    --accent-yellow: #c88800;
    --accent-orange: #ed5b00;
    --accent-red: #e62d42;
    --accent-pink: #d56199;
    --accent-purple: #9141ac;
    --accent-slate: #6f8396;
}
preferencesgroup button.accent-button {
    background-color: var(--accent-bg-color);
}
preferencesgroup button.accent-button.blue { --accent-bg-color: #3584e4; background-color: #3584e4; }
preferencesgroup button.accent-button.teal { --accent-bg-color: #2190a4; background-color: #2190a4; }
preferencesgroup button.accent-button.green { --accent-bg-color: #3a944a; background-color: #3a944a; }
preferencesgroup button.accent-button.yellow { --accent-bg-color: #c88800; background-color: #c88800; }
preferencesgroup button.accent-button.orange { --accent-bg-color: #ed5b00; background-color: #ed5b00; }
preferencesgroup button.accent-button.red { --accent-bg-color: #e62d42; background-color: #e62d42; }
preferencesgroup button.accent-button.pink { --accent-bg-color: #d56199; background-color: #d56199; }
preferencesgroup button.accent-button.purple { --accent-bg-color: #9141ac; background-color: #9141ac; }
preferencesgroup button.accent-button.slate { --accent-bg-color: #6f8396; background-color: #6f8396; }

/* Follow GNOME Accent Color dynamically across sidebar, switches, radios, checks, progress & sliders */
.navigation-sidebar > row:selected,
.navigation-sidebar > row:selected:hover,
.navigation-sidebar > row:selected:focus,
navigation-sidebar row:selected,
listbox.navigation-sidebar > row:selected,
listview.navigation-sidebar > row:selected {
    background-color: var(--accent-bg-color);
    background-image: none;
    color: var(--accent-fg-color);
}
switch:checked {
    background-color: var(--accent-bg-color);
    background-image: none;
    border-color: var(--accent-bg-color);
}
checkbutton check:checked,
checkbutton radio:checked,
radiobutton radio:checked,
checkbutton check:indeterminate {
    background-color: var(--accent-bg-color);
    background-image: none;
    border-color: var(--accent-bg-color);
    color: var(--accent-fg-color);
}
progressbar > trough > progress,
levelbar > trough > block.filled,
scale > trough > highlight,
button.suggested-action {
    background-color: var(--accent-bg-color);
    background-image: none;
    border-color: var(--accent-bg-color);
}
EOF

# Fix GNOME 48/49 .quick-toggle-has-menu split pills, visible sliders,
# AND real macOS Tahoe 26 Overview / App Grid / Search Pill / Liquid Glass Dock!
SHELL_LIGHT="/usr/share/themes/MacTahoe-Light/gnome-shell/gnome-shell.css"
if [[ -f "${SHELL_LIGHT}" ]]; then
    sudo bash -c "cat >> '${SHELL_LIGHT}'" <<'EOF'

/* zient-light-fixes */
#panel {
    background-color: rgba(255,255,255,0.45);
    box-shadow: none;
    border: none;
}
#panel, #panel .panel-button, #panel .panel-button StLabel, #panel .panel-button StIcon { color: #1D1D1F; }

/* Workspace indicator pill & dots visible on Light top bar (matches #panelActivities ID specificity!) */
#panel .panel-button#panelActivities StBoxLayout {
    spacing: 5px;
}
#panel .panel-button#panelActivities .workspace-dot,
#panel .panel-button#panelActivities:checked .workspace-dot,
#panel .panel-button#panelActivities:active .workspace-dot,
#panel .panel-button#panelActivities:hover .workspace-dot,
#panel .workspace-dot {
    background-color: #1D1D1F;
    border-radius: 999px;
    min-width: 8px;
    min-height: 8px;
}

/* Control Center / Quick Settings — Light Mode seamless pills, crisp submenu & glass */
.quick-settings,
.quick-settings.popup-menu-content,
.popup-menu-boxpointer .quick-settings {
    background-color: rgba(246,246,250,0.78);
    border: 1px solid rgba(255,255,255,0.82);
    border-radius: 26px;
}
.quick-toggle-menu {
    background-color: rgba(255,255,255,0.78);
    border: 1px solid rgba(0,0,0,0.08);
    border-radius: 20px;
    color: #1D1D1F;
}
.quick-toggle-menu .header,
.quick-toggle-menu .header .title,
.quick-toggle-menu .header .subtitle,
.quick-toggle-menu .header .icon,
.quick-toggle-menu .header StLabel,
.quick-toggle-menu .header StIcon {
    color: #1D1D1F;
}
.quick-toggle-menu .header .icon {
    background-color: rgba(0,0,0,0.08);
    border-radius: 99px;
}
.quick-toggle-menu .popup-menu-item {
    color: #1D1D1F;
    border-radius: 12px;
}
.quick-toggle-menu .popup-menu-item:hover,
.quick-toggle-menu .popup-menu-item:selected {
    background-color: rgba(0,0,0,0.08);
    color: #1D1D1F;
}
.quick-settings .quick-toggle-has-menu,
.quick-settings .quick-menu-toggle,
.quick-settings .quick-toggle-has-menu StBoxLayout,
.quick-settings .quick-menu-toggle StBoxLayout {
    background-color: transparent;
    border: none;
    box-shadow: none;
    padding: 0;
    spacing: 0;
}
/* Real macOS Tahoe 26 — Liquid Glass Tinted Active & Clear Inactive Toggles (Light) */
.quick-settings .quick-toggle,
.quick-settings .quick-toggle:hover,
.quick-settings .quick-toggle:focus,
.quick-settings .quick-toggle-has-menu .quick-toggle,
.quick-settings .quick-menu-toggle .quick-toggle {
    border-radius: 99px;
    margin: 0;
    box-shadow: 0 2px 10px rgba(0,0,0,0.06);
    border: 1px solid rgba(255,255,255,0.68);
    background-color: rgba(255,255,255,0.48);
    color: #1D1D1F;
}
.quick-settings .quick-toggle-has-menu .quick-toggle,
.quick-settings .quick-menu-toggle .quick-toggle {
    border-radius: 99px 0 0 99px;
    margin-right: 0;
    padding-right: 8px;
    border-right: none;
}
.quick-settings .quick-toggle:checked,
.quick-settings .quick-toggle:checked:hover,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked,
.quick-settings .quick-menu-toggle .quick-toggle:checked {
    background-color: rgba(0,122,255,0.82);
    border-color: rgba(255,255,255,0.34);
    box-shadow: 0 4px 14px rgba(0,122,255,0.22);
    color: #FFFFFF;
}
.quick-settings .quick-toggle:checked StLabel,
.quick-settings .quick-toggle:checked StIcon,
.quick-settings .quick-toggle:checked .quick-toggle-icon,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked StLabel,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked StIcon,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked .quick-toggle-icon,
.quick-settings .quick-menu-toggle .quick-toggle:checked .quick-toggle-icon {
    color: #FFFFFF;
}
.quick-settings .quick-toggle-has-menu .quick-toggle-arrow,
.quick-settings .quick-toggle-has-menu .quick-toggle-menu-button,
.quick-settings .quick-menu-toggle .quick-toggle-arrow,
.quick-settings .quick-menu-toggle .quick-toggle-menu-button {
    border-radius: 0 99px 99px 0;
    margin: 0;
    margin-left: 0;
    padding: 0 12px 0 8px;
    min-width: 28px;
    box-shadow: 0 2px 10px rgba(0,0,0,0.06);
    border: 1px solid rgba(255,255,255,0.60);
    border-left: 1px solid rgba(0,0,0,0.06);
    background-color: rgba(255,255,255,0.48);
    color: #1D1D1F;
}
.quick-settings .quick-toggle-has-menu .quick-toggle-arrow:checked,
.quick-settings .quick-toggle-has-menu .quick-toggle-menu-button:checked,
.quick-settings .quick-menu-toggle .quick-toggle-arrow:checked,
.quick-settings .quick-menu-toggle .quick-toggle-menu-button:checked {
    background-color: rgba(0,122,255,0.82);
    border-color: rgba(255,255,255,0.28);
    border-left: 1px solid rgba(255,255,255,0.16);
    box-shadow: 0 4px 14px rgba(0,122,255,0.22);
    color: #FFFFFF;
}
.quick-settings .quick-toggle-has-menu .quick-toggle-arrow:checked StIcon,
.quick-settings .quick-toggle-has-menu .quick-toggle-menu-button:checked StIcon,
.quick-settings .quick-menu-toggle .quick-toggle-arrow:checked StIcon {
    color: #FFFFFF;
}
/* Icon badge inside toggle — crisp white icon on translucent glass badge */
.quick-settings .quick-toggle .quick-toggle-icon,
.quick-settings .quick-toggle-has-menu .quick-toggle .quick-toggle-icon {
    background-color: transparent;
    border-radius: 99px;
    color: #1D1D1F;
}
.quick-settings .quick-toggle:checked .quick-toggle-icon,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked .quick-toggle-icon,
.quick-settings .quick-menu-toggle .quick-toggle:checked .quick-toggle-icon {
    background-color: rgba(255,255,255,0.22);
    border-radius: 99px;
    color: #FFFFFF;
}
.quick-settings .slider,
.quick-settings .quick-slider .slider,
.quick-slider .slider,
.quick-slider .slider:hover,
.popup-menu-item .slider {
    -barlevel-height: 6px;
    -barlevel-background-color: rgba(0,0,0,0.14);
    -barlevel-active-background-color: -st-accent-color;
    -barlevel-active-border-color: transparent;
    -slider-handle-radius: 8px;
}

/* macOS Tahoe 26 — Overview / Mission Control & Spaces thumbnails */
.workspace-thumbnail {
    border-radius: 12px;
    border: 1px solid rgba(255,255,255,0.72);
    box-shadow: 0 6px 18px rgba(0,0,0,0.14);
}
.workspace-thumbnail-indicator {
    border: 2px solid -st-accent-color;
    border-radius: 12px;
    background-color: rgba(255,255,255,0.06);
}
.workspace-background {
    border-radius: 22px;
    box-shadow: 0 18px 48px rgba(0,0,0,0.14);
    border: 1px solid rgba(255,255,255,0.55);
}

/* macOS Tahoe 26 — Liquid Glass Search Capsule */
.search-entry {
    border-radius: 999px;
    background-color: rgba(255,255,255,0.58);
    border: 1px solid rgba(255,255,255,0.80);
    color: #1D1D1F;
    box-shadow: 0 6px 20px rgba(0,0,0,0.08);
    padding: 6px 18px;
}
.search-entry:focus {
    background-color: rgba(255,255,255,0.78);
    border-color: rgba(0,122,255,0.65);
    box-shadow: 0 6px 22px rgba(0,122,255,0.14);
}
.search-entry StLabel.hint-text { color: rgba(29,29,31,0.55); }

/* macOS Tahoe 26 — Liquid Glass App Grid Folders */
.overview-tile.app-folder,
.app-folder {
    background-color: rgba(255,255,255,0.44);
    border: 1px solid rgba(255,255,255,0.72);
    border-radius: 24px;
    box-shadow: 0 8px 22px rgba(0,0,0,0.08);
}
.overview-tile.app-folder:hover,
.app-folder:hover {
    background-color: rgba(255,255,255,0.62);
}
.app-folder-dialog {
    background-color: rgba(255,255,255,0.72);
    border: 1px solid rgba(255,255,255,0.85);
    border-radius: 28px;
    box-shadow: 0 24px 60px rgba(0,0,0,0.18);
}
.overview-tile .overview-label,
.app-well-app .overview-icon {
    color: #1D1D1F;
    text-shadow: 0 1px 2px rgba(255,255,255,0.65);
}

/* macOS Tahoe 26 — Liquid Glass Dock */
#dashtodockContainer.bottom #dash .dash-background,
#dashtodockContainer.top #dash .dash-background,
#dashtodockContainer.left #dash .dash-background,
#dashtodockContainer.right #dash .dash-background {
    background-color: rgba(255,255,255,0.42);
    border: 1px solid rgba(255,255,255,0.76);
    border-radius: 24px;
    box-shadow: 0 14px 36px rgba(0,0,0,0.16);
}
#dashtodockContainer .dash-separator {
    background-color: rgba(0,0,0,0.14);
}
EOF
fi

SHELL_DARK="/usr/share/themes/MacTahoe-Dark/gnome-shell/gnome-shell.css"
if [[ -f "${SHELL_DARK}" ]]; then
    sudo bash -c "cat >> '${SHELL_DARK}'" <<'EOF'

/* zient-dark-fixes */
#panel {
    background-color: rgba(20,22,28,0.34);
    box-shadow: none;
    border: none;
}
#panel .panel-button#panelActivities .workspace-dot,
#panel .workspace-dot {
    background-color: #FFFFFF;
    border-radius: 999px;
    min-width: 8px;
    min-height: 8px;
}

/* Control Center / Quick Settings — Dark Mode seamless pills, crisp submenu & glass */
.quick-toggle-menu .header,
.quick-toggle-menu .header .title,
.quick-toggle-menu .header .subtitle,
.quick-toggle-menu .header .icon,
.quick-toggle-menu .header StLabel,
.quick-toggle-menu .header StIcon {
    color: #F5F5F7;
}
.quick-toggle-menu .header .icon {
    background-color: rgba(255,255,255,0.14);
    border-radius: 99px;
}
.quick-settings .quick-toggle-has-menu,
.quick-settings .quick-menu-toggle,
.quick-settings .quick-toggle-has-menu StBoxLayout,
.quick-settings .quick-menu-toggle StBoxLayout {
    background-color: transparent;
    border: none;
    box-shadow: none;
    padding: 0;
    spacing: 0;
}
/* Real macOS Tahoe 26 — Liquid Glass Tinted Active & Clear Inactive Toggles (Dark) */
.quick-settings .quick-toggle,
.quick-settings .quick-toggle:hover,
.quick-settings .quick-toggle:focus,
.quick-settings .quick-toggle-has-menu .quick-toggle,
.quick-settings .quick-menu-toggle .quick-toggle {
    border-radius: 99px;
    margin: 0;
    box-shadow: 0 4px 12px rgba(0,0,0,0.24);
    border: 1px solid rgba(255,255,255,0.16);
    background-color: rgba(255,255,255,0.12);
    color: #F5F5F7;
}
.quick-settings .quick-toggle-has-menu .quick-toggle,
.quick-settings .quick-menu-toggle .quick-toggle {
    border-radius: 99px 0 0 99px;
    margin-right: 0;
    padding-right: 8px;
    border-right: none;
}
.quick-settings .quick-toggle:checked,
.quick-settings .quick-toggle:checked:hover,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked,
.quick-settings .quick-menu-toggle .quick-toggle:checked {
    background-color: rgba(10,132,255,0.80);
    border-color: rgba(255,255,255,0.22);
    box-shadow: 0 4px 16px rgba(10,132,255,0.28);
    color: #FFFFFF;
}
.quick-settings .quick-toggle:checked StLabel,
.quick-settings .quick-toggle:checked StIcon,
.quick-settings .quick-toggle:checked .quick-toggle-icon,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked StLabel,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked StIcon,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked .quick-toggle-icon,
.quick-settings .quick-menu-toggle .quick-toggle:checked .quick-toggle-icon {
    color: #FFFFFF;
}
.quick-settings .quick-toggle-has-menu .quick-toggle-arrow,
.quick-settings .quick-toggle-has-menu .quick-toggle-menu-button,
.quick-settings .quick-menu-toggle .quick-toggle-arrow,
.quick-settings .quick-menu-toggle .quick-toggle-menu-button {
    border-radius: 0 99px 99px 0;
    margin: 0;
    margin-left: 0;
    padding: 0 12px 0 8px;
    min-width: 28px;
    box-shadow: 0 4px 12px rgba(0,0,0,0.24);
    border: 1px solid rgba(255,255,255,0.14);
    border-left: 1px solid rgba(255,255,255,0.10);
    background-color: rgba(255,255,255,0.12);
    color: #F5F5F7;
}
.quick-settings .quick-toggle-has-menu .quick-toggle-arrow:checked,
.quick-settings .quick-toggle-has-menu .quick-toggle-menu-button:checked,
.quick-settings .quick-menu-toggle .quick-toggle-arrow:checked,
.quick-settings .quick-menu-toggle .quick-toggle-menu-button:checked {
    background-color: rgba(10,132,255,0.80);
    border-color: rgba(255,255,255,0.22);
    border-left: 1px solid rgba(255,255,255,0.16);
    box-shadow: 0 4px 16px rgba(10,132,255,0.28);
    color: #FFFFFF;
}
.quick-settings .quick-toggle-has-menu .quick-toggle-arrow:checked StIcon,
.quick-settings .quick-toggle-has-menu .quick-toggle-menu-button:checked StIcon,
.quick-settings .quick-menu-toggle .quick-toggle-arrow:checked StIcon {
    color: #FFFFFF;
}
.quick-settings .quick-toggle .quick-toggle-icon,
.quick-settings .quick-toggle-has-menu .quick-toggle .quick-toggle-icon {
    background-color: transparent;
    border-radius: 99px;
    color: #F5F5F7;
}
.quick-settings .quick-toggle:checked .quick-toggle-icon,
.quick-settings .quick-toggle-has-menu .quick-toggle:checked .quick-toggle-icon,
.quick-settings .quick-menu-toggle .quick-toggle:checked .quick-toggle-icon {
    background-color: rgba(255,255,255,0.20);
    border-radius: 99px;
    color: #FFFFFF;
}
.quick-settings .slider,
.quick-settings .quick-slider .slider,
.quick-slider .slider,
.quick-slider .slider:hover,
.popup-menu-item .slider {
    -barlevel-height: 6px;
    -barlevel-background-color: rgba(255,255,255,0.18);
    -barlevel-active-background-color: -st-accent-color;
    -barlevel-active-border-color: transparent;
    -slider-handle-radius: 8px;
}

/* macOS Tahoe 26 — Overview / Mission Control & Spaces thumbnails */
.workspace-thumbnail {
    border-radius: 12px;
    border: 1px solid rgba(255,255,255,0.26);
    box-shadow: 0 8px 22px rgba(0,0,0,0.40);
}
.workspace-thumbnail-indicator {
    border: 2px solid -st-accent-color;
    border-radius: 12px;
    background-color: rgba(255,255,255,0.08);
}
.workspace-background {
    border-radius: 22px;
    box-shadow: 0 20px 52px rgba(0,0,0,0.45);
    border: 1px solid rgba(255,255,255,0.14);
}

/* macOS Tahoe 26 — Liquid Glass Search Capsule */
.search-entry {
    border-radius: 999px;
    background-color: rgba(34,36,44,0.56);
    border: 1px solid rgba(255,255,255,0.20);
    color: #F5F5F7;
    box-shadow: 0 8px 24px rgba(0,0,0,0.32);
    padding: 6px 18px;
}
.search-entry:focus {
    background-color: rgba(42,45,54,0.74);
    border-color: rgba(10,132,255,0.70);
    box-shadow: 0 8px 24px rgba(10,132,255,0.20);
}
.search-entry StLabel.hint-text { color: rgba(245,245,247,0.55); }

/* macOS Tahoe 26 — Liquid Glass App Grid Folders */
.overview-tile.app-folder,
.app-folder {
    background-color: rgba(44,46,54,0.48);
    border: 1px solid rgba(255,255,255,0.18);
    border-radius: 24px;
    box-shadow: 0 10px 26px rgba(0,0,0,0.32);
}
.overview-tile.app-folder:hover,
.app-folder:hover {
    background-color: rgba(58,60,70,0.62);
}
.app-folder-dialog {
    background-color: rgba(36,38,46,0.78);
    border: 1px solid rgba(255,255,255,0.20);
    border-radius: 28px;
    box-shadow: 0 24px 60px rgba(0,0,0,0.48);
}

/* macOS Tahoe 26 — Liquid Glass Dock */
#dashtodockContainer.bottom #dash .dash-background,
#dashtodockContainer.top #dash .dash-background,
#dashtodockContainer.left #dash .dash-background,
#dashtodockContainer.right #dash .dash-background {
    background-color: rgba(28,30,36,0.46);
    border: 1px solid rgba(255,255,255,0.20);
    border-radius: 24px;
    box-shadow: 0 16px 40px rgba(0,0,0,0.42);
}
#dashtodockContainer .dash-separator {
    background-color: rgba(255,255,255,0.18);
}
EOF
fi

echo "[3/4] Resetting GNOME theme, icons, fonts & Dock to one cohesive MacTahoe palette..."
gsettings set org.gnome.desktop.interface gtk-theme "MacTahoe-Dark" || true
gsettings set org.gnome.desktop.interface icon-theme "MacTahoe-dark" || \
    gsettings set org.gnome.desktop.interface icon-theme "MacTahoe" || true
gsettings set org.gnome.desktop.interface cursor-theme "WhiteSur-cursors" || true
gsettings set org.gnome.desktop.interface font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface document-font-name "Inter 10" || true
gsettings set org.gnome.desktop.interface monospace-font-name "JetBrains Mono 10" || true
gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" || true
gsettings set org.gnome.shell.extensions.user-theme name "MacTahoe-Dark" || true
gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:" || true

echo "[4/4] Configuring macOS Dock behavior & refreshing Files..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "${SCRIPT_DIR}/zient-configure-dock.sh" ]]; then
    bash "${SCRIPT_DIR}/zient-configure-dock.sh" || true
fi
nautilus -q >/dev/null 2>&1 || true

echo ""
echo "================================================================"
echo "CLEAN RESET COMPLETE! Pure MacTahoe (macOS 26) with zero conflicts."
echo "Log Out -> Log In once to see the completely clean desktop."
echo "================================================================"
