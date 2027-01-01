#!/usr/bin/env bash
# Zient OS — Configure macOS-style Dock Behavior & App Interaction
# Works with dash-to-dock (instant, no theme re-download required).
# Usage:
#   bash zient-defaults/bin/zient-configure-dock.sh
set -euo pipefail

SCHEMA="org.gnome.shell.extensions.dash-to-dock"
GSET=(gsettings)

# Auto-detect schema dir if installed as a user/system extension outside default glib path
if ! gsettings list-keys "${SCHEMA}" >/dev/null 2>&1; then
    for cand in \
        "${HOME}/.local/share/gnome-shell/extensions/dash-to-dock@micxgx.gmail.com/schemas" \
        "/usr/share/gnome-shell/extensions/dash-to-dock@micxgx.gmail.com/schemas"
    do
        if [[ -d "${cand}" ]]; then
            GSET=(gsettings --schemadir "${cand}")
            break
        fi
    done
fi

set_key() {
    local key="$1"
    local val="$2"
    "${GSET[@]}" set "${SCHEMA}" "${key}" "${val}" 2>/dev/null || echo "  [SKIP] ${key}"
}

echo "[1/4] Enabling Dock layout & floating geometry..."
gnome-extensions enable dash-to-dock@micxgx.gmail.com 2>/dev/null || true
set_key dock-position "'BOTTOM'"
set_key extend-height "false"
set_key always-center-icons "true"
set_key dash-max-icon-size "52"
set_key icon-size-fixed "false"
set_key show-apps-at-top "false"
set_key show-favorites "true"
set_key show-running "true"
set_key show-trash "true"
set_key show-mounts "true"
set_key show-mounts-network "true"
set_key isolate-workspaces "false"
set_key isolate-monitors "false"
set_key disable-overview-on-startup "true"

echo "[2/4] Configuring macOS-style app click, scroll, preview & running dots..."
# Single click: focus app; if already focused (1 window) -> minimize; multiple windows -> live previews
set_key click-action "'focus-minimize-or-previews'"
set_key shift-click-action "'launch'"
set_key middle-click-action "'launch'"
set_key scroll-action "'cycle-windows'"
set_key show-windows-preview "true"
set_key running-indicator-style "'DOTS'"
set_key custom-theme-running-dots-color "'#007AFF'"
set_key custom-theme-running-dots-border-color "'#FFFFFF'"
set_key running-indicator-dominant-color "false"
set_key hot-keys "true"

echo "[3/4] Configuring smart auto-hide (visible on desktop, hides for maximized/fullscreen windows)..."
set_key dock-fixed "false"
set_key intellihide "true"
set_key intellihide-mode "'MAXIMIZED_WINDOWS'"
set_key autohide "true"
set_key autohide-in-fullscreen "true"
set_key show-delay "0.1"
set_key hide-delay "0.2"
set_key animation-time "0.2"
set_key animate-show-apps "true"

echo "[4/4] Tuning Liquid Glass dock transparency..."
set_key transparency-mode "'DYNAMIC'"
set_key background-opacity "0.42"
set_key apply-custom-theme "false"

echo ""
echo "================================================================"
echo "DONE! macOS-style Dock behavior & app interactions applied:"
echo "  - Click running app : Focus / Minimize / Multi-window Previews"
echo "  - Middle/Shift click: Open new window"
echo "  - Scroll on icon    : Cycle app windows"
echo "  - Super + 1..9      : Launch or switch pinned apps"
echo "  - Running indicator : macOS-style glowing dots"
echo "  - Auto-hide         : Hides on maximized/fullscreen, reveals on hover"
echo "================================================================"
