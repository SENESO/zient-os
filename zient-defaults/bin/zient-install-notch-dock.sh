#!/usr/bin/env bash
# Zient OS — Install Notch Island (Dynamic Island / MacBook Notch) + Dash2Dock Animated (Wave Zoom Dock)
# Run as your normal user (NO sudo!):
#   bash zient-defaults/bin/zient-install-notch-dock.sh
set -euo pipefail

EXT_ROOT="${HOME}/.local/share/gnome-shell/extensions"
WORK_DIR="$(mktemp -d /tmp/zient-notch-dock.XXXXXX)"
trap 'rm -rf "${WORK_DIR}"' EXIT
mkdir -p "${EXT_ROOT}"

install_ext_from_repo() {
    local repo_url="$1"
    local name="$2"
    local dir="${WORK_DIR}/${name}"
    echo "Downloading ${name}..."
    if ! git clone --depth 1 "${repo_url}" "${dir}"; then
        echo "  [SKIP] Could not clone ${repo_url}"
        return 0
    fi

    # Prefer upstream metadata.json directory if present
    local meta
    meta="$(find "${dir}" -maxdepth 3 -name 'metadata.json' -print -quit 2>/dev/null || true)"
    if [[ -n "${meta}" ]]; then
        local src_dir uuid
        src_dir="$(dirname "${meta}")"
        uuid="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["uuid"])' "${meta}" 2>/dev/null || true)"
        if [[ -n "${uuid}" ]]; then
            rm -rf "${EXT_ROOT}/${uuid}"
            cp -r "${src_dir}" "${EXT_ROOT}/${uuid}"
            if [[ -d "${EXT_ROOT}/${uuid}/schemas" ]] && command -v glib-compile-schemas >/dev/null 2>&1; then
                glib-compile-schemas "${EXT_ROOT}/${uuid}/schemas" || true
            fi
            echo "  [OK] Installed ${uuid}"
            echo "${uuid}" > "${WORK_DIR}/${name}.uuid"
            return 0
        fi
    fi

    # Fallback: run upstream install.sh if available
    if [[ -f "${dir}/install.sh" ]]; then
        (cd "${dir}" && bash install.sh) || echo "  [WARN] ${name}/install.sh returned non-zero"
    elif [[ -f "${dir}/Makefile" ]] && command -v make >/dev/null 2>&1; then
        (cd "${dir}" && make install) || echo "  [WARN] ${name} make install returned non-zero"
    fi
}

echo "[1/3] Installing Notch Island (MacBook Notch / Dynamic Island)..."
install_ext_from_repo "https://github.com/RavanaYogan/notch-island.git" "notch-island"

echo "[2/3] Installing Dash2Dock Animated (macOS wave magnification Dock)..."
install_ext_from_repo "https://github.com/icedman/dash2dock-lite.git" "dash2dock-lite"

echo "[3/3] Enabling Notch Island & Dash2Dock Animated (keeps Dash to Dock if fallback needed)..."
D2D_OK=0
if [[ -f "${WORK_DIR}/dash2dock-lite.uuid" ]]; then
    d2d_uuid="$(cat "${WORK_DIR}/dash2dock-lite.uuid")"
    if gnome-extensions enable "${d2d_uuid}" 2>/dev/null; then
        D2D_OK=1
        gnome-extensions disable dash-to-dock@micxgx.gmail.com 2>/dev/null || true
        echo "  [OK] Enabled ${d2d_uuid} and switched off Dash to Dock"
    else
        echo "  [WARN] ${d2d_uuid} will activate after Log Out -> Log In (keeping Dash to Dock enabled for now)."
    fi
else
    echo "  [WARN] Dash2Dock Animated was not installed — keeping Dash to Dock enabled."
fi

if [[ -f "${WORK_DIR}/notch-island.uuid" ]]; then
    notch_uuid="$(cat "${WORK_DIR}/notch-island.uuid")"
    gnome-extensions enable "${notch_uuid}" 2>/dev/null || echo "  (Will activate after Log Out -> Log In: ${notch_uuid})"
fi

if [[ "${D2D_OK}" -eq 0 ]]; then
    gnome-extensions enable dash-to-dock@micxgx.gmail.com 2>/dev/null || true
fi

echo ""
echo "================================================================"
echo "DONE! Log Out -> Log In once to load Notch Island & Dash2Dock Animated."
echo "Then tune Wave Magnification / Notch settings in Extension Manager."
echo "================================================================"
