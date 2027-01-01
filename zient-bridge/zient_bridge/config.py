"""Central paths and runtime presets for Zient Bridge."""

from __future__ import annotations

import os
from pathlib import Path

PACKAGE_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = PACKAGE_ROOT / "data"
COMPATIBILITY_DB_PATH = DATA_DIR / "compatibility-db.json"

DEFAULT_STATE_DIR = Path(
    os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")
) / "zient-bridge"
PREFIXES_DIR = DEFAULT_STATE_DIR / "prefixes"
APPS_REGISTRY_PATH = DEFAULT_STATE_DIR / "installed_apps.json"

RUNNER_PROFILES: dict[str, dict[str, object]] = {
    "standard": {
        "label": "Standard Windows App",
        "runner": "wine-staging",
        "win_version": "win10",
        "dxvk": False,
        "vkd3d": False,
        "winetricks": ["corefonts", "vcrun2022"],
    },
    "dotnet": {
        "label": "Windows .NET / Business App",
        "runner": "wine-staging",
        "win_version": "win10",
        "dxvk": False,
        "vkd3d": False,
        "winetricks": ["corefonts", "vcrun2022", "dotnet48"],
    },
    "gaming": {
        "label": "Windows Game (DirectX 11/12)",
        "runner": "proton-ge",
        "win_version": "win10",
        "dxvk": True,
        "vkd3d": True,
        "winetricks": ["corefonts", "vcrun2022"],
    },
}
