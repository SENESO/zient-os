# Zient OS — Engineering Architecture

## 1. System Base & Kernel
- **Upstream Base**: Pop!_OS 24.04 LTS (Ubuntu 24.04 LTS base with System76 kernel, hardware enablement, and GPU driver packaging).
- **Desktop Environment**: COSMIC (Wayland, Rust-based) configured with Zient branding, Dock + optional classic taskbar layout, and Arabic (RTL) + English locales.
- **Filesystem & Resilience**: `ext4` (default compatibility) or `btrfs` (recommended with automatic Timeshift snapshots before upgrades).

## 2. Zient Bridge (Windows Compatibility Layer)
`zient-bridge/` handles `.exe` and `.msi` files seamlessly:
1. **MIME Integration**: Clicking any `.exe` or `.msi` triggers `zient-bridge-gui`.
2. **Pre-Flight Compatibility Check** (`compatibility.py` + `data/compatibility-db.json`):
   - Categorizes targets as: `native_recommended`, `excellent`, `good`, `needs_vm`, or `unsupported_anticheat`.
   - Clearly explains kernel-level anti-cheat (e.g., Vanguard) and unsupported DRM/Adobe limitations instead of failing silently.
3. **Isolated Prefix Manager** (`prefix_manager.py`):
   - Creates per-app isolated Wine prefixes under `~/.local/share/zient-bridge/prefixes/<app-slug>/`.
   - Automatically selects runner (`proton-ge`, `wine-staging`, or `bottles`) and runtime dependencies (`vcrun2022`, `dotnet48`, `corefonts`, `dxvk`, `vkd3d`).
   - Generates desktop shortcuts automatically so installed Windows apps appear right in the Zient launcher.

## 3. Zient Setup (Windows-Style Installer & Dual Boot)
`zient-setup/` configures **Calamares** with a modern Windows/macOS-inspired QSS theme:
- Full visual disk layout bar with **Create / Delete / Format / Resize** (`ext4`, `btrfs`, `fat32`, `ntfs`).
- **Auto-detect Windows**: `scripts/detect-windows-dualboot.sh` inspects EFI System Partitions for `Microsoft/Boot/bootmgfw.efi` without modifying Windows partitions.
- **Safe Bootloader**: Configures `GRUB` with `GRUB_DISABLE_OS_PROBER=false` so Windows Boot Manager is added cleanly alongside Zient OS.

## 4. Zero-Terminal Defaults (`zient-defaults/`)
- **First-Boot Service**: Enables Flathub, verifies GPU drivers, configures Arabic/English fonts, and creates an initial system restore point when supported.
- **Unified Software Story**: Flatpak (Flathub) + `.deb` GUI installer + AppImage support + `Zient Bridge` Windows recipes.

## 5. Build Pipeline (`build/` & `.github/workflows/`)
- `build/build-iso.sh` unpacks an official Pop!_OS ISO, injects Zient packages, branding, Calamares configuration, `zient-bridge`, and defaults inside a clean `chroot`, then rebuilds a hybrid UEFI/BIOS bootable ISO (`xorriso`).
- `.github/workflows/build-zient-iso.yml` runs automated Python/JSON/YAML validation on every push and supports manual ISO builds on Ubuntu runners.
