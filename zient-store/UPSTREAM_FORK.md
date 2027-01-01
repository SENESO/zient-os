# Zient Store (Fork of `pop-os/cosmic-store`)

**Zient Store** builds on top of **COSMIC Store** (`https://github.com/pop-os/cosmic-store`), the modern Rust + `libcosmic` app store used by **Pop!_OS 24.04 LTS**.

## Why `cosmic-store` instead of `pop-os/shop`?
- **Fast & Modern**: Written in Rust with `libcosmic`, native Wayland support.
- **Actively Maintained**: Official Pop!_OS 24.04+ store (replacing legacy `pop-os/shop`).
- **Open Source (GPL-3.0)**: Legal to fork, rebrand, and customize for Zient OS while keeping modifications under GPL-3.0 and preserving upstream attribution.

## Zient Customizations Applied
1. **Rebranding**: Renames desktop entry, window metadata, and Arabic/English labels to `Zient Store` / `متجر زينت` using `patches/apply_branding.py`.
2. **Unified Windows + Linux Catalog**: Shares `zient-store/catalog.json` with `zient-center` so curated Flatpak, APT, and `Zient Bridge` (`.exe`/`.msi`) recipes stay in sync.
3. **Graceful Launch Fallback**: `zient-defaults/desktop/zient-store.desktop` launches `zient-store` first, falling back to `cosmic-store` or `gnome-software` if the custom fork binary is not yet built.
4. **Future Rust UI Extensions**:
   - Dedicated **Windows Apps & Games** tab powered by `zient-bridge` compatibility checks.
   - Pre-update **Timeshift Restore Point** hook (`zient-restore create`).
   - Smart native-alternative banner when searching for Windows-only apps.

## Building the Fork (Ubuntu 24.04 / WSL2 / GitHub Actions)
```bash
bash zient-store/build-cosmic-store-fork.sh
```
Or run the GitHub Actions workflow **Zient OS CI & ISO Builder** with `build_cosmic_store=true`.
