#!/usr/bin/env bash
# Clones pop-os/cosmic-store (GPL-3.0), applies Zient Store rebranding patches,
# and builds the native Rust/Wayland `zient-store` binary.
# Usage: bash zient-store/build-cosmic-store-fork.sh [output-dir]
set -euo pipefail

UPSTREAM_URL="${COSMIC_STORE_REPO:-https://github.com/pop-os/cosmic-store.git}"
UPSTREAM_REF="${COSMIC_STORE_REF:-master}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="$(realpath -m "${1:-${SCRIPT_DIR}/dist}")"
BUILD_DIR="$(mktemp -d /tmp/zient-store-fork.XXXXXX)"

cleanup() {
    rm -rf "${BUILD_DIR}"
}
trap cleanup EXIT

echo "[Zient Store] Checking build dependencies..."
for bin in git cargo python3; do
    if ! command -v "${bin}" >/dev/null 2>&1; then
        echo "ERROR: Missing required tool '${bin}'. Install git, rustc/cargo, and python3 on Ubuntu 24.04."
        exit 1
    fi
done

echo "[Zient Store] Cloning upstream COSMIC Store (${UPSTREAM_REF})..."
git clone --depth 1 --branch "${UPSTREAM_REF}" "${UPSTREAM_URL}" "${BUILD_DIR}/cosmic-store"

echo "[Zient Store] Applying Zient Store rebranding patch..."
python3 "${SCRIPT_DIR}/patches/apply_branding.py" "${BUILD_DIR}/cosmic-store"

echo "[Zient Store] Building release binary with Cargo..."
cargo build --release --manifest-path "${BUILD_DIR}/cosmic-store/Cargo.toml"

mkdir -p "${OUT_DIR}"
cp "${BUILD_DIR}/cosmic-store/target/release/cosmic-store" "${OUT_DIR}/zient-store"
chmod +x "${OUT_DIR}/zient-store"
cp "${SCRIPT_DIR}/catalog.json" "${OUT_DIR}/catalog.json"

echo "[Zient Store] Built native binary at: ${OUT_DIR}/zient-store"
