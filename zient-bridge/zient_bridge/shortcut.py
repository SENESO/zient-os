"""Automatic Linux desktop shortcut generator for apps installed via Zient Bridge."""

from __future__ import annotations

from pathlib import Path

from .prefix_manager import InstallPlan

DEFAULT_APPS_DIR = Path.home() / ".local" / "share" / "applications"


def build_desktop_entry(plan: InstallPlan) -> str:
    """Return a valid freedesktop.org .desktop entry for launching an isolated Wine app."""
    return "\n".join(
        [
            "[Desktop Entry]",
            "Type=Application",
            f"Name={plan.app_name}",
            f"Comment=Windows app managed by Zient Bridge ({plan.runner})",
            f"Exec=env WINEPREFIX=\"{plan.prefix_path}\" wine \"{plan.installer_path}\"",
            "Icon=wine",
            "Terminal=false",
            "Categories=Utility;Application;" if not plan.dxvk else "Categories=Game;",
            "StartupNotify=true",
            "",
        ]
    )


def create_desktop_shortcut(plan: InstallPlan, apps_dir: Path = DEFAULT_APPS_DIR) -> Path:
    apps_dir.mkdir(parents=True, exist_ok=True)
    shortcut_path = apps_dir / f"zient-win-{plan.slug}.desktop"
    shortcut_path.write_text(build_desktop_entry(plan), encoding="utf-8")
    return shortcut_path
