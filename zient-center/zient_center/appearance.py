"""macOS-style Appearance manager (Light / Dark / Auto + Accent Color) for Zient OS."""

from __future__ import annotations

import json
import os
from dataclasses import asdict, dataclass
from datetime import datetime
from pathlib import Path

CONFIG_PATH = Path(
    os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")
) / "zient" / "appearance.json"

ACCENT_COLORS: dict[str, str] = {
    "Blue": "#2563EB",
    "Cyan": "#06B6D4",
    "Indigo": "#6366F1",
    "Emerald": "#10B981",
    "Rose": "#F43F5E",
    "Amber": "#F59E0B",
}

WALLPAPERS: dict[str, str] = {
    "dark": "/usr/share/backgrounds/zient/zient-wallpaper-dark.png",
    "light": "/usr/share/backgrounds/zient/zient-wallpaper-light.png",
}

THEME_PALETTES: dict[str, dict[str, str]] = {
    "dark": {
        "bg": "#0F172A",
        "surface": "#1E293B",
        "surface_alt": "#334155",
        "text": "#F8FAFC",
        "muted": "#94A3B8",
    },
    "light": {
        "bg": "#F1F5F9",
        "surface": "#FFFFFF",
        "surface_alt": "#E2E8F0",
        "text": "#0F172A",
        "muted": "#475569",
    },
}


@dataclass
class AppearanceConfig:
    mode: str = "dark"  # light | dark | auto
    accent_name: str = "Blue"
    dock_position: str = "bottom"  # bottom | left | right
    dock_size: int = 48
    corner_radius: int = 14
    natural_scrolling: bool = True

    @property
    def accent_hex(self) -> str:
        return ACCENT_COLORS.get(self.accent_name, ACCENT_COLORS["Blue"])

    def resolved_mode(self, hour: int | None = None) -> str:
        if self.mode in ("light", "dark"):
            return self.mode
        current_hour = datetime.now().hour if hour is None else hour
        return "light" if 7 <= current_hour < 19 else "dark"

    @property
    def wallpaper_path(self) -> str:
        return WALLPAPERS[self.resolved_mode()]

    @property
    def palette(self) -> dict[str, str]:
        return THEME_PALETTES[self.resolved_mode()]


def load_appearance(path: Path = CONFIG_PATH) -> AppearanceConfig:
    if not path.exists():
        return AppearanceConfig()
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
        return AppearanceConfig(
            mode=str(raw.get("mode", "dark")) if raw.get("mode") in ("light", "dark", "auto") else "dark",
            accent_name=str(raw.get("accent_name", "Blue")) if raw.get("accent_name") in ACCENT_COLORS else "Blue",
            dock_position=str(raw.get("dock_position", "bottom")),
            dock_size=int(raw.get("dock_size", 48)),
            corner_radius=int(raw.get("corner_radius", 14)),
            natural_scrolling=bool(raw.get("natural_scrolling", True)),
        )
    except Exception:
        return AppearanceConfig()


def save_appearance(cfg: AppearanceConfig, path: Path = CONFIG_PATH) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    payload = asdict(cfg)
    payload["resolved_mode"] = cfg.resolved_mode()
    payload["accent_hex"] = cfg.accent_hex
    payload["wallpaper_path"] = cfg.wallpaper_path
    path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")
    return path
