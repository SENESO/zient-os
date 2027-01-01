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

echo "[3/3] Switching from plain Dash to Dock -> Dash2Dock Animated & enabling Notch Island..."
gnome-extensions disable dash-to-dock@micxgx.gmail.com 2>/dev/null || true
for f in "${WORK_DIR}"/*.uuid; do
    [[ -f "${f}" ]] || continue
    uuid="$(cat "${f}")"
    gnome-extensions enable "${uuid}" 2>/dev/null || echo "  (Will activate after Log Out -> Log In: ${uuid})"
done

echo ""
echo "================================================================"
echo "DONE! Log Out -> Log In once to load Notch Island & Dash2Dock Animated."
echo "Then tune Wave Magnification / Notch settings in Extension Manager."
echo "================================================================"
