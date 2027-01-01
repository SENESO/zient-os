#!/usr/bin/env bash
# Scans existing Zient Bridge prefixes for already-installed Windows apps (e.g. WinRAR),
# registers their native Launchpad shortcuts + MIME defaults, and adds Windows-style
# right-click Nautilus context-menu actions!
# Run as your normal user (NO sudo!):
#   bash zient-defaults/bin/zient-register-installed-win-apps.sh
set -euo pipefail

export PYTHONPATH="/opt/zient-bridge:${PYTHONPATH:-}"
PREFIXES_DIR="${HOME}/.local/share/zient-bridge/prefixes"
SCRIPTS_DIR="${HOME}/.local/share/nautilus/scripts"
mkdir -p "${SCRIPTS_DIR}"

echo "[1/3] Re-registering already-installed Windows apps & MIME defaults..."
python3 - <<'PY'
from pathlib import Path
from zient_bridge.prefix_manager import InstallPlan
from zient_bridge.shortcut import create_desktop_shortcut, find_installed_executables

prefixes_dir = Path.home() / ".local" / "share" / "zient-bridge" / "prefixes"
if not prefixes_dir.exists():
    print("  No Zient Bridge prefixes found yet.")
    raise SystemExit(0)

count = 0
for prefix in sorted(prefixes_dir.iterdir()):
    if not prefix.is_dir():
        continue
    exes = find_installed_executables(prefix)
    if not exes:
        continue
    exe = exes[0]
    slug = prefix.name
    app_name = exe.stem
    plan = InstallPlan(
        app_name=app_name,
        slug=slug,
        installer_path=str(exe),
        prefix_path=str(prefix),
        runner="wine-staging",
        win_version="win10",
        dxvk=False,
        vkd3d=False,
        winetricks=(),
        commands=(),
    )
    shortcut = create_desktop_shortcut(plan)
    print(f"  [OK] {app_name} -> {shortcut}")
    count += 1

print(f"  Registered {count} installed Windows app(s).")
PY

echo "[2/3] Adding Windows-style WinRAR right-click menu scripts (if WinRAR is installed)..."
WINRAR_EXE="$(find "${PREFIXES_DIR}" -iname 'WinRAR.exe' -print -quit 2>/dev/null || true)"
if [[ -n "${WINRAR_EXE}" ]]; then
    WINRAR_PREFIX="${WINRAR_EXE%%/drive_c/*}"

    cat >"${SCRIPTS_DIR}/Open with WinRAR" <<EOF
#!/usr/bin/env bash
exec zient-win-open "${WINRAR_PREFIX}" "${WINRAR_EXE}" "\$1"
EOF
    chmod +x "${SCRIPTS_DIR}/Open with WinRAR"

    cat >"${SCRIPTS_DIR}/Extract Here (WinRAR)" <<EOF
#!/usr/bin/env bash
DIR="\$(dirname "\$1")"
WIN_FILE="\$(WINEPREFIX="${WINRAR_PREFIX}" winepath -w "\$1" 2>/dev/null || echo "Z:\${1//\//\\\\}")"
WIN_DIR="\$(WINEPREFIX="${WINRAR_PREFIX}" winepath -w "\$DIR" 2>/dev/null || echo "Z:\${DIR//\//\\\\}")"
WINEPREFIX="${WINRAR_PREFIX}" WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml= wine "${WINRAR_EXE}" x "\${WIN_FILE}" "\${WIN_DIR}\\\\"
EOF
    chmod +x "${SCRIPTS_DIR}/Extract Here (WinRAR)"

    cat >"${SCRIPTS_DIR}/Add to Archive… (WinRAR)" <<EOF
#!/usr/bin/env bash
# WinRAR.exe doesn't expose a CLI flag for Explorer's COM "Add to archive..." dialog,
# so open WinRAR's real GUI directly at the selected folder (full RAR/ZIP/split/password/progress!).
TARGET_DIR="\$1"
[[ -d "\$TARGET_DIR" ]] || TARGET_DIR="\$(dirname "\$1")"
WIN_DIR="\$(WINEPREFIX="${WINRAR_PREFIX}" winepath -w "\$TARGET_DIR" 2>/dev/null || echo "Z:\${TARGET_DIR//\//\\\\}")"
WINEPREFIX="${WINRAR_PREFIX}" WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml= wine "${WINRAR_EXE}" "\${WIN_DIR}\\\\"
EOF
    chmod +x "${SCRIPTS_DIR}/Add to Archive… (WinRAR)"
    rm -f "${SCRIPTS_DIR}/Add to Archive (WinRAR)"

    echo "  [OK] Added right-click menu: Open, Extract Here & Add to Archive… (WinRAR GUI + progress bar)"
else
    echo "  (WinRAR.exe not found in any prefix yet — install WinRAR first, then re-run this script.)"
fi

echo "[3/3] Refreshing desktop database & Files (Nautilus)..."
update-desktop-database "${HOME}/.local/share/applications" >/dev/null 2>&1 || true
nautilus -q >/dev/null 2>&1 || true
echo "DONE!"
