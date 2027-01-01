"""Isolated Wine/Proton prefix planner and manager for Zient Bridge."""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from .compatibility import CompatibilityReport
from .config import APPS_REGISTRY_PATH, PREFIXES_DIR, RUNNER_PROFILES


def slugify_app_name(name: str) -> str:
    stem = Path(name).stem.lower()
    slug = re.sub(r"[^a-z0-9]+", "-", stem).strip("-")
    return slug or "windows-app"


@dataclass(frozen=True)
class InstallPlan:
    app_name: str
    slug: str
    installer_path: str
    prefix_path: str
    runner: str
    win_version: str
    dxvk: bool
    vkd3d: bool
    winetricks: tuple[str, ...]
    commands: tuple[list[str], ...]

    def to_dict(self) -> dict[str, Any]:
        return {
            "app_name": self.app_name,
            "slug": self.slug,
            "installer_path": self.installer_path,
            "prefix_path": self.prefix_path,
            "runner": self.runner,
            "win_version": self.win_version,
            "dxvk": self.dxvk,
            "vkd3d": self.vkd3d,
            "winetricks": list(self.winetricks),
            "commands": [list(cmd) for cmd in self.commands],
        }


def build_install_plan(
    installer_path: str | Path,
    report: CompatibilityReport,
    prefixes_root: Path = PREFIXES_DIR,
) -> InstallPlan:
    path = Path(installer_path)
    slug = slugify_app_name(report.matched_entry or path.name)
    profile = RUNNER_PROFILES.get(report.recommended_profile, RUNNER_PROFILES["standard"])
    prefix_dir = prefixes_root / slug

    tricks: list[str] = list(profile["winetricks"])  # type: ignore[arg-type]
    for trick in report.recommended_winetricks:
        if trick not in tricks:
            tricks.append(trick)

    dxvk = bool(profile["dxvk"])
    vkd3d = bool(profile["vkd3d"])
    if dxvk and "dxvk" not in tricks:
        tricks.append("dxvk")
    if vkd3d and "vkd3d" not in tricks:
        tricks.append("vkd3d")

    commands: list[list[str]] = [
        ["wineboot", "--init"],
        ["winetricks", "-q", *tricks],
    ]
    if path.suffix.lower() == ".msi":
        commands.append(["msiexec", "/i", str(path)])
    else:
        commands.append(["wine", str(path)])

    return InstallPlan(
        app_name=report.matched_entry or path.stem,
        slug=slug,
        installer_path=str(path),
        prefix_path=str(prefix_dir),
        runner=str(profile["runner"]),
        win_version=str(profile["win_version"]),
        dxvk=dxvk,
        vkd3d=vkd3d,
        winetricks=tuple(tricks),
        commands=tuple(commands),
    )


def register_app(plan: InstallPlan, registry_path: Path = APPS_REGISTRY_PATH) -> None:
    registry_path.parent.mkdir(parents=True, exist_ok=True)
    data: dict[str, Any] = {}
    if registry_path.exists():
        with registry_path.open("r", encoding="utf-8") as fh:
            data = json.load(fh)
    data[plan.slug] = plan.to_dict()
    with registry_path.open("w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2, ensure_ascii=False)


def execute_install_plan(
    plan: InstallPlan,
    dry_run: bool = False,
    fast_launch: bool = False,
) -> tuple[bool, str]:
    if dry_run:
        return True, f"[DRY-RUN] Ready to install '{plan.app_name}' into {plan.prefix_path}"

    required_bins = ["wine", "wineboot"]
    if not fast_launch and plan.winetricks:
        required_bins.append("winetricks")
    missing = [b for b in required_bins if shutil.which(b) is None]
    if missing:
        return (
            False,
            f"Missing runtime tools: {', '.join(missing)}. Run this on Zient OS (Linux) with Wine installed.",
        )

    prefix = Path(plan.prefix_path)
    prefix.mkdir(parents=True, exist_ok=True)
    log_path = prefix.parent.parent / "last-run.log"
    log_path.parent.mkdir(parents=True, exist_ok=True)
    env = os.environ.copy()
    env["WINEPREFIX"] = str(prefix)
    env["WINEARCH"] = "win64"
    # Suppress ugly Wine Mono/Gecko/debug popups so apps feel completely native
    env["WINEDEBUG"] = "-all"
    env["WINEDLLOVERRIDES"] = "mscoree,mshtml="

    already_initialized = (prefix / "system.reg").exists()
    commands = [cmd for cmd in plan.commands if not (fast_launch and cmd[0] == "winetricks")]
    with log_path.open("a", encoding="utf-8") as log_fh:
        log_fh.write(f"\n=== Launching {plan.app_name} ({plan.installer_path}) ===\n")
        for cmd in commands:
            step_env = env
            if cmd[0] == "wineboot":
                if already_initialized:
                    continue
                # Initialize Wine prefix headlessly so the "Wine configuration is being updated" dialog never appears
                step_env = env.copy()
                step_env.pop("DISPLAY", None)
                step_env.pop("WAYLAND_DISPLAY", None)
            proc = subprocess.run(cmd, env=step_env, stdout=log_fh, stderr=log_fh, check=False)
            if proc.returncode != 0 and cmd[0] != "wineboot":
                return False, f"Command failed ({proc.returncode}): {' '.join(cmd)} (see {log_path})"

    register_app(plan)
    try:
        from .shortcut import create_desktop_shortcut

        create_desktop_shortcut(plan)
    except Exception:
        pass
    return True, f"Installed '{plan.app_name}' successfully in {plan.prefix_path}"
