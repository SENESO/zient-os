#!/usr/bin/env bash
# One-time setup script for building Zient OS ISOs locally on Ubuntu 24.04 / WSL2.
set -euo pipefail

echo "[Zient Local Setup] Installing ISO build dependencies..."
sudo apt-get update -y
sudo apt-get install -y \
    squashfs-tools \
    xorriso \
    rsync \
    curl \
    python3 \
    git \
    dosfstools \
    mtools

echo "[Zient Local Setup] Ready!"
echo "Build example (using D: drive temp space to keep C: free):"
echo "  sudo ZIENT_WORK_DIR=/mnt/d/zient-tmp bash build/build-iso.sh /mnt/d/pop-os_24.04_amd64.iso /mnt/d/win/Zient/out/zient-os-24.04-amd64.iso"
