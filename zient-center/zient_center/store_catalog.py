"""Unified Zient Store catalog loader (Flatpak + Native + Windows Bridge recipes)."""

from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path
from typing import Any

CATALOG_PATH = Path(__file__).resolve().parent.parent.parent / "zient-store" / "catalog.json"


@dataclass(frozen=True)
class StoreApp:
    id: str
    name: str
    category: str
    source_type: str  # flatpak | apt | zient-bridge | web
    description: str
    install_ref: str
    arabic_name: str = ""

    @property
    def install_command(self) -> list[str]:
        if self.source_type == "flatpak":
            return ["flatpak", "install", "-y", "flathub", self.install_ref]
        if self.source_type == "apt":
            return ["pkexec", "apt-get", "install", "-y", self.install_ref]
        if self.source_type == "web":
            return ["xdg-open", self.install_ref]
        return ["zient-bridge-gui", self.install_ref]


def load_catalog(path: Path = CATALOG_PATH) -> list[StoreApp]:
    payload: dict[str, Any] = json.loads(path.read_text(encoding="utf-8"))
    apps: list[StoreApp] = []
    for item in payload.get("apps", []):
        apps.append(
            StoreApp(
                id=str(item["id"]),
                name=str(item["name"]),
                arabic_name=str(item.get("arabic_name", "")),
                category=str(item.get("category", "General")),
                source_type=str(item["source_type"]),
                description=str(item["description"]),
                install_ref=str(item["install_ref"]),
            )
        )
    return apps


def filter_catalog(apps: list[StoreApp], query: str = "", category: str = "All") -> list[StoreApp]:
    q = query.strip().lower()
    result: list[StoreApp] = []
    for app in apps:
        if category not in ("", "All") and app.category != category:
            continue
        if q:
            haystack = f"{app.name} {app.arabic_name} {app.description} {app.category}".lower()
            if q not in haystack:
                continue
        result.append(app)
    return result
