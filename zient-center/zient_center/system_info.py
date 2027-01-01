"""System diagnostics & status helpers for Zient Control Center (cross-platform safe)."""

from __future__ import annotations

import os
import platform
import shutil
import subprocess
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class SystemSummary:
    os_name: str
    kernel: str
    architecture: str
    cpu_cores: int
    disk_free_gb: float
    dual_boot_status: str
    flatpak_available: bool
    wine_available: bool
    timeshift_available: bool


def _read_os_name() -> str:
    os_release = Path("/etc/os-release")
    if os_release.exists():
        for line in os_release.read_text(encoding="utf-8", errors="ignore").splitlines():
            if line.startswith("PRETTY_NAME="):
                return line.split("=", 1)[1].strip().strip('"')
    return f"Zient OS Preview ({platform.system()} host)"


def _read_dual_boot_status() -> str:
    marker = Path("/var/lib/zient/windows-dualboot.status")
    if marker.exists():
        text = marker.read_text(encoding="utf-8", errors="ignore").strip()
        if text.startswith("WINDOWS_FOUND=") and text != "WINDOWS_FOUND=NONE":
            return f"Windows Dual Boot detected ({text.split('=', 1)[1]})"
        return "Single OS mode (no Windows EFI detected)"
    return "Will auto-detect on Zient OS boot"


def collect_system_summary(target_path: str | Path = "/") -> SystemSummary:
    check_path = Path(target_path)
    if not check_path.exists():
        check_path = Path.cwd()
    usage = shutil.disk_usage(check_path)
    free_gb = round(usage.free / (1024**3), 1)
    return SystemSummary(
        os_name=_read_os_name(),
        kernel=platform.release(),
        architecture=platform.machine() or "unknown",
        cpu_cores=os.cpu_count() or 1,
        disk_free_gb=free_gb,
        dual_boot_status=_read_dual_boot_status(),
        flatpak_available=shutil.which("flatpak") is not None,
        wine_available=shutil.which("wine") is not None,
        timeshift_available=shutil.which("timeshift") is not None,
    )


def run_quick_action(action: str) -> tuple[bool, str]:
    """Execute safe zero-terminal desktop actions or report preview status on non-Linux hosts."""
    action_map: dict[str, list[str]] = {
        "open_store": ["gnome-software"],
        "open_bridge": ["zient-bridge-gui"],
        "open_drivers": ["gnome-control-center"],
        "open_partitions": ["gparted"],
        "create_snapshot": ["zient-restore", "create"],
        "open_restore": ["zient-restore", "gui"],
        "check_dualboot": ["zient-detect-windows-dualboot"],
    }
    cmd = action_map.get(action)
    if cmd is None:
        return False, f"Unknown action: {action}"

    if shutil.which(cmd[0]) is None:
        return (
            False,
            f"'{cmd[0]}' is available once running inside Zient OS (Linux).",
        )

    try:
        if action in {"check_dualboot", "create_snapshot"}:
            proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
            out = (proc.stdout or proc.stderr).strip() or "Completed."
            return proc.returncode == 0, out
        subprocess.Popen(cmd)
        return True, f"Launched {cmd[0]}."
    except OSError as exc:
        return False, str(exc)
