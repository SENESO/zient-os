"""Lightweight live CPU, RAM & Disk monitor for Zient Island (cross-platform safe)."""

from __future__ import annotations

import shutil
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class SystemStats:
    cpu_percent: float
    ram_percent: float
    ram_used_gb: float
    ram_total_gb: float
    disk_free_gb: float


_prev_cpu: tuple[int, int] | None = None


def read_cpu_percent() -> float:
    global _prev_cpu
    stat_path = Path("/proc/stat")
    if not stat_path.exists():
        return 0.0
    try:
        parts = [int(x) for x in stat_path.read_text(encoding="utf-8").splitlines()[0].split()[1:]]
        idle = parts[3] + (parts[4] if len(parts) > 4 else 0)
        total = sum(parts)
        if _prev_cpu is None:
            _prev_cpu = (idle, total)
            return 0.0
        prev_idle, prev_total = _prev_cpu
        _prev_cpu = (idle, total)
        dt = total - prev_total
        if dt <= 0:
            return 0.0
        return round(100.0 * (1.0 - (idle - prev_idle) / dt), 1)
    except Exception:
        return 0.0


def read_ram_stats() -> tuple[float, float, float]:
    meminfo = Path("/proc/meminfo")
    if not meminfo.exists():
        return 0.0, 0.0, 0.0
    try:
        vals: dict[str, int] = {}
        for line in meminfo.read_text(encoding="utf-8").splitlines():
            key, rest = line.split(":", 1)
            vals[key] = int(rest.strip().split()[0])  # kB
        total_kb = vals.get("MemTotal", 1)
        avail_kb = vals.get("MemAvailable", vals.get("MemFree", 0))
        used_kb = max(0, total_kb - avail_kb)
        pct = round(100.0 * used_kb / total_kb, 1)
        return pct, round(used_kb / (1024**2), 1), round(total_kb / (1024**2), 1)
    except Exception:
        return 0.0, 0.0, 0.0


def collect_stats(disk_path: str | Path = "/") -> SystemStats:
    p = Path(disk_path)
    if not p.exists():
        p = Path.cwd()
    free_gb = round(shutil.disk_usage(p).free / (1024**3), 1)
    ram_pct, ram_used, ram_total = read_ram_stats()
    return SystemStats(
        cpu_percent=read_cpu_percent(),
        ram_percent=ram_pct,
        ram_used_gb=ram_used,
        ram_total_gb=ram_total,
        disk_free_gb=free_gb,
    )
