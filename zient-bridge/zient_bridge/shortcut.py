"""Automatic Linux desktop shortcut generator for apps installed via Zient Bridge."""

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

from .prefix_manager import InstallPlan

DEFAULT_APPS_DIR = Path.home() / ".local" / "share" / "applications"
DEFAULT_ICONS_DIR = Path.home() / ".local" / "share" / "icons"

SKIP_EXE_TOKENS = (
    "unins",
    "setup",
    "install",
    "update",
    "crash",
    "helper",
    "reporter",
    "vcredist",
    "dxsetup",
    "dotnet",
)


def find_installed_executables(prefix_path: Path) -> list[Path]:
    """Discover real installed application .exe files inside a Wine prefix."""
    candidates: list[Path] = []
    for rel in ("drive_c/Program Files", "drive_c/Program Files (x86)"):
        root = prefix_path / rel
        if not root.exists():
            continue
        for exe in root.rglob("*.exe"):
            lower = exe.name.lower()
            if any(tok in lower for tok in SKIP_EXE_TOKENS):
                continue
            candidates.append(exe)
    # Prefer top-level larger app binaries first
    candidates.sort(key=lambda p: (len(p.parts), -p.stat().st_size if p.exists() else 0))
    return candidates


def extract_exe_icon(exe_path: Path, slug: str, icons_dir: Path = DEFAULT_ICONS_DIR) -> str:
    """Extract a clean transparent PNG icon for the installed app, or fall back to a generic icon."""
    thumbnailer = shutil.which("zient-exe-thumbnailer")
    if not thumbnailer:
        return "application-x-executable"
    icons_dir.mkdir(parents=True, exist_ok=True)
    out_icon = icons_dir / f"zient-win-{slug}.png"
    proc = subprocess.run([thumbnailer, str(exe_path), str(out_icon), "256"], check=False)
    if proc.returncode == 0 and out_icon.exists() and out_icon.stat().st_size > 0:
        return str(out_icon)
    return "application-x-executable"


def build_desktop_entry(
    plan: InstallPlan,
    target_exe: Path | None = None,
    icon: str = "application-x-executable",
) -> str:
    """Return a valid freedesktop.org .desktop entry for launching an installed Windows app natively."""
    exe = str(target_exe) if target_exe is not None else plan.installer_path
    return "\n".join(
        [
            "[Desktop Entry]",
            "Type=Application",
            f"Name={plan.app_name}",
            f"Comment={plan.app_name} (managed seamlessly by Zient OS)",
            (
                f"Exec=env WINEPREFIX=\"{plan.prefix_path}\" WINEDEBUG=-all "
                f"WINEDLLOVERRIDES=mscoree,mshtml= wine \"{exe}\""
            ),
            f"Icon={icon}",
            "Terminal=false",
            "Categories=Game;" if plan.dxvk else "Categories=Utility;Application;",
            "StartupNotify=true",
            "",
        ]
    )


def create_desktop_shortcut(
    plan: InstallPlan,
    apps_dir: Path = DEFAULT_APPS_DIR,
    icons_dir: Path = DEFAULT_ICONS_DIR,
) -> Path:
    apps_dir.mkdir(parents=True, exist_ok=True)
    prefix = Path(plan.prefix_path)
    installed = find_installed_executables(prefix)
    target_exe = installed[0] if installed else Path(plan.installer_path)
    icon = extract_exe_icon(target_exe, plan.slug, icons_dir=icons_dir)

    shortcut_path = apps_dir / f"zient-win-{plan.slug}.desktop"
    shortcut_path.write_text(build_desktop_entry(plan, target_exe=target_exe, icon=icon), encoding="utf-8")

    if shutil.which("update-desktop-database"):
        subprocess.run(["update-desktop-database", str(apps_dir)], check=False)
    return shortcut_path
