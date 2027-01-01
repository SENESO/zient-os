"""CLI entrypoint for Zient Bridge."""

from __future__ import annotations

import argparse
import json
import sys

from .compatibility import check_compatibility
from .prefix_manager import build_install_plan, execute_install_plan


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="zient-bridge",
        description="Zero-terminal Windows .exe / .msi compatibility helper for Zient OS.",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    check_p = sub.add_parser("check", help="Check Windows app/game compatibility before installing.")
    check_p.add_argument("target", help="Path or filename of the .exe or .msi installer.")

    install_p = sub.add_parser("install", help="Create an isolated prefix and install a Windows app/game.")
    install_p.add_argument("target", help="Path to the .exe or .msi installer.")
    install_p.add_argument("--dry-run", action="store_true", help="Print the plan without executing Wine.")

    args = parser.parse_args(argv)
    report = check_compatibility(args.target)

    if args.command == "check":
        print(json.dumps(report.to_dict(), indent=2, ensure_ascii=False))
        return 0

    plan = build_install_plan(args.target, report)
    if args.dry_run:
        ok, msg = execute_install_plan(plan, dry_run=True)
        print(json.dumps({"report": report.to_dict(), "plan": plan.to_dict(), "message": msg}, indent=2, ensure_ascii=False))
        return 0 if ok else 1

    if report.status in {"unsupported_anticheat", "needs_vm"}:
        print(f"[Zient Bridge] WARNING: {report.summary}", file=sys.stderr)
        return 2

    ok, msg = execute_install_plan(plan, dry_run=False)
    print(msg, file=sys.stdout if ok else sys.stderr)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
