"""Pre-flight compatibility checker for Windows executables and installers."""

from __future__ import annotations

import json
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from .config import COMPATIBILITY_DB_PATH

SUPPORTED_EXTENSIONS = {".exe", ".msi"}


@dataclass(frozen=True)
class CompatibilityReport:
    target_name: str
    status: str  # native_recommended | excellent | good | needs_vm | unsupported_anticheat | unknown
    recommended_profile: str
    summary: str
    native_alternative: str | None = None
    recommended_winetricks: tuple[str, ...] = ()
    matched_entry: str | None = None

    def to_dict(self) -> dict[str, Any]:
        return {
            "target_name": self.target_name,
            "status": self.status,
            "recommended_profile": self.recommended_profile,
            "summary": self.summary,
            "native_alternative": self.native_alternative,
            "recommended_winetricks": list(self.recommended_winetricks),
            "matched_entry": self.matched_entry,
        }


def load_compatibility_db(db_path: Path = COMPATIBILITY_DB_PATH) -> list[dict[str, Any]]:
    with db_path.open("r", encoding="utf-8") as fh:
        payload = json.load(fh)
    return list(payload.get("entries", []))


def check_compatibility(target: str | Path, db_path: Path = COMPATIBILITY_DB_PATH) -> CompatibilityReport:
    path = Path(target)
    name = path.name
    lower_name = name.lower()

    if path.suffix.lower() not in SUPPORTED_EXTENSIONS:
        return CompatibilityReport(
            target_name=name,
            status="unknown",
            recommended_profile="standard",
            summary=f"Unsupported file extension '{path.suffix or 'none'}'. Zient Bridge handles .exe and .msi files.",
        )

    for entry in load_compatibility_db(db_path):
        patterns = entry.get("patterns", [])
        if any(re.search(pat, lower_name, re.IGNORECASE) for pat in patterns):
            return CompatibilityReport(
                target_name=name,
                status=str(entry["status"]),
                recommended_profile=str(entry.get("profile", "standard")),
                summary=str(entry["summary"]),
                native_alternative=entry.get("native_alternative"),
                recommended_winetricks=tuple(entry.get("winetricks", [])),
                matched_entry=str(entry["name"]),
            )

    is_game_hint = any(token in lower_name for token in ("game", "launcher", "setup_dx", "steam", "epic", "gog"))
    return CompatibilityReport(
        target_name=name,
        status="good",
        recommended_profile="gaming" if is_game_hint else "standard",
        summary=(
            "Not in curated database yet. Zient Bridge will create an isolated Windows 10 prefix "
            "with VC++ 2022 and core fonts automatically."
        ),
        recommended_winetricks=("corefonts", "vcrun2022"),
    )
