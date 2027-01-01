"""Silent, zero-friction double-click launcher for Windows .exe / .msi files."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

from .compatibility import CompatibilityReport, check_compatibility
from .prefix_manager import build_install_plan, execute_install_plan


def _notify(title: str, body: str) -> None:
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "-a", "Zient OS", title, body], check=False)


def decide_launch_action(report: CompatibilityReport) -> str:
    """Return 'auto_run' for silent launch, or 'show_dialog' when user guidance is needed."""
    if report.status in {"excellent", "good", "native_recommended"}:
        return "auto_run"
    return "show_dialog"


def auto_launch(target: str | Path, dry_run: bool = False) -> int:
    path = Path(target)
    report = check_compatibility(path)
    decision = decide_launch_action(report)

    if decision == "show_dialog":
        # Open friendly GTK4/Tkinter dialog only when the app needs VM / Dual Boot / is unsupported
        if not dry_run and shutil.which("zient-bridge-gui"):
            subprocess.Popen(["zient-bridge-gui", str(path)])
            return 0
        print(f"[Zient] {report.summary}", file=sys.stderr)
        return 2

    plan = build_install_plan(path, report)
    if not dry_run:
        _notify("Opening Windows App", f"Starting {path.stem}…")
    ok, msg = execute_install_plan(plan, dry_run=dry_run, fast_launch=True)
    if not ok:
        if not dry_run:
            _notify("Could not open app", msg)
        print(msg, file=sys.stderr)
        return 1
    if dry_run:
        print(msg)
    return 0


def main(argv: list[str] | None = None) -> int:
    args = sys.argv[1:] if argv is None else argv
    dry_run = "--dry-run" in args
    targets = [a for a in args if a != "--dry-run"]
    if not targets:
        # No file passed (clicked Dock icon) -> open the Zient Bridge window
        if shutil.which("zient-bridge-gui"):
            subprocess.Popen(["zient-bridge-gui"])
            return 0
        print("Usage: zient-bridge-auto <file.exe|file.msi> [--dry-run]", file=sys.stderr)
        return 1
    return auto_launch(targets[0], dry_run=dry_run)


if __name__ == "__main__":
    raise SystemExit(main())
