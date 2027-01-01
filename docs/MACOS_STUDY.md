# Zient OS — Complete macOS Architecture & UX Study (v0.5)

This document maps **every core pillar of macOS** (appearance, shell, apps, gestures, windowing, system tools, and security) to its **original, legal, native Zient OS implementation** on top of **Pop!_OS 26.04 LTS + COSMIC**.

> **Design Principle**: Zient OS uses **100% original branding, wallpapers, and open-source components** — capturing the *fluidity, polish, clarity, and zero-terminal simplicity* of macOS while adding **Windows app/game compatibility (`Zient Bridge`)** and **full open Linux power**.

---

## 1. Appearance & Dynamic Theming (Settings → Appearance)
| macOS Feature | Zient OS Implementation |
|---|---|
| **Light / Dark / Auto** mode switch | Live theme selector in **Zient Control Center → Appearance** (switches COSMIC theme + matching Light/Dark wallpaper). |
| **Accent Color** picker | Blue (`#2563EB`), Cyan (`#06B6D4`), Indigo (`#6366F1`), Emerald (`#10B981`), Rose (`#F43F5E`), Amber (`#F59E0B`). |
| **Dynamic Wallpapers** | Original `zient-wallpaper-dark.png` & `zient-wallpaper-light.png` installed to `/usr/share/backgrounds/zient/`. |
| **Typography** | `Inter` (clean geometric UI equivalent to SF Pro) + `Noto Sans Arabic` (crisp RTL) + `JetBrains Mono` (code). |
| **Corner Radii & Glass** | Consistent `12px–16px` rounded corners, translucent panels, subtle shadows, smooth Wayland animations. |

## 2. Shell, Menu Bar & Dock
| macOS Feature | Zient OS Implementation |
|---|---|
| **Top Menu Bar** | Translucent `30px` top panel: Zient logo/Applications (left), Date & Clock (center), Language (`EN/AR`), Accessibility, Audio, Wi-Fi, Battery, Power & Control Center (right). |
| **Floating Glass Dock** | Centered bottom Dock with rounded pill backdrop, `44px–52px` icons, subtle magnification/hover feedback, running app indicator dots, Trash at right edge. |
| **Control Center** | Unified quick-settings panel (Wi-Fi, Bluetooth, Brightness, Volume, Night Light, Appearance toggle). |
| **Notification Center** | Right-edge slide-out notifications + Do Not Disturb toggle. |
| **Launchpad / App Grid** | Full-screen rounded icon grid (`Applications`) with instant search and category folders. |

## 3. Core Desktop Productivity
| macOS Feature | Zient OS Implementation |
|---|---|
| **Spotlight (`Cmd+Space` / `Super`)** | Unified launcher searching apps, files, calculator math, settings, and web in one keystroke. |
| **Quick Look (`Space`)** | Instant preview of images, PDFs, audio, video, and code from the Files manager. |
| **Mission Control (`Super+Tab`)** | Smooth overview showing all open windows and virtual workspaces side-by-side. |
| **Finder (Files)** | Sidebar favorites (Home, Desktop, Documents, Downloads, Pictures, Drives), Miller/List/Grid views, tags, tabs, `Alt+←/→/↑`. |
| **Hot Corners & Gestures** | 3-finger swipe for workspaces & overview, pinch to zoom, natural scrolling enabled by default. |
| **Window Controls** | Clean rounded controls (Close / Minimize / Maximize) + familiar `Super+Arrows` Windows snapping. |

## 4. System Settings Organization (macOS Ventura/Sequoia style)
Sidebar-grouped zero-terminal settings inside **Zient Control Center**:
- **Appearance** (Light / Dark / Auto, Accent Color, Wallpaper, Icon size, Dock position)
- **Apps & Store** (Zient Store + `COSMIC Store` fork + **ArtCraft** creative/office suite)
- **Windows Compatibility** (`Zient Bridge`, isolated `.exe`/`.msi` prefixes, Steam/Proton-GE, Windows VM readiness)
- **Displays & Sound** (Multi-monitor, scaling, Night Light, input/output devices)
- **Network & Bluetooth** (Wi-Fi, Ethernet, VPN, Wireless devices)
- **Language & Keyboard** (Arabic RTL + English, `Alt+Shift` switcher, **75 unified shortcuts**)
- **Storage, Disks & Dual Boot** (Visual partition manager, Windows Boot Manager detector)
- **Time Machine / Recovery** (`Timeshift` / `zient-restore` automatic pre-update snapshots)

## 5. Brand Identity Touchpoints (Zero Leftover Upstream Branding)
1. **Bootloader (`GRUB` / `ISOLINUX`)**: `Try or Install Zient OS` + `CDLABEL=ZIENT_OS_26_04`
2. **Boot Splash (`Plymouth`)**: `zient-logo.png` on `#0F172A` background
3. **Desktop Wallpapers**: `zient-wallpaper-dark.png` & `zient-wallpaper-light.png`
4. **System Identity (`os-release`)**: `Zient OS 26.04 LTS (Astra)` (kept `distinst`-compatible during live install, finalized automatically on first boot!)
5. **App Store**: `Zient Store` (`pop-os/cosmic-store` GPL-3.0 fork with unified `catalog.json`)
