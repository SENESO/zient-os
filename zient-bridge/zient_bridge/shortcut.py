"""Automatic Linux desktop shortcut generator for apps installed via Zient Bridge."""

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

from .prefix_manager import InstallPlan

DEFAULT_APPS_DIR = Path.home() / ".local" / "share" / "applications"
DEFAULT_ICONS_DIR = Path.home() / ".local" / "share" / "icons"

APP_MIME_MAP: dict[str, tuple[str, ...]] = {
    "winrar": ("application/vnd.rar", "application/x-rar", "application/x-rar-compressed"),
    "7-zip": ("application/x-7z-compressed",),
    "7z": ("application/x-7z-compressed",),
    "notepad": ("text/plain", "text/x-log"),
    "npp": ("text/plain", "text/x-log"),
    "photoshop": ("image/vnd.adobe.photoshop",),
    "sumatrapdf": ("application/pdf",),
}


def detect_mime_types(app_name: str, slug: str) -> tuple[str, ...]:
    """Return known MIME types that a newly installed Windows app should handle natively."""
    haystack = f"{app_name} {slug}".lower()
    found: list[str] = []
    for token, mimes in APP_MIME_MAP.items():
        if token in haystack:
            for mime in mimes:
                if mime not in found:
                    found.append(mime)
    return tuple(found)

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
    mime_types: tuple[str, ...] = (),
) -> str:
    """Return a valid freedesktop.org .desktop entry for launching an installed Windows app natively."""
    exe = str(target_exe) if target_exe is not None else plan.installer_path
    lines = [
        "[Desktop Entry]",
        "Type=Application",
        f"Name={plan.app_name}",
        f"Comment={plan.app_name} (managed seamlessly by Zient OS)",
        f'Exec=zient-win-open "{plan.prefix_path}" "{exe}" %f',
        f"Icon={icon}",
        "Terminal=false",
        "Categories=Game;" if plan.dxvk else "Categories=Utility;Application;",
        "StartupNotify=true",
    ]
    if mime_types:
        lines.append(f"MimeType={';'.join(mime_types)};")
    lines.append("")
    return "\n".join(lines)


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
    mime_types = detect_mime_types(plan.app_name, plan.slug)

    shortcut_path = apps_dir / f"zient-win-{plan.slug}.desktop"
    shortcut_path.write_text(
        build_desktop_entry(plan, target_exe=target_exe, icon=icon, mime_types=mime_types),
        encoding="utf-8",
    )

    if shutil.which("update-desktop-database"):
        subprocess.run(["update-desktop-database", str(apps_dir)], check=False)
    if mime_types and shutil.which("xdg-mime"):
        for mime in mime_types:
            subprocess.run(["xdg-mime", "default", shortcut_path.name, mime], check=False)
    return shortcut_path
