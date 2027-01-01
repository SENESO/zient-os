"""Idempotent rebranding patcher for a cloned pop-os/cosmic-store working tree."""

from __future__ import annotations

import argparse
import re
from pathlib import Path

REPLACEMENTS: list[tuple[str, str]] = [
    ("Name=COSMIC Store", "Name=Zient Store"),
    ("GenericName=COSMIC Store", "GenericName=Zient Store"),
    ("Comment=Install, update, and remove applications", "Comment=Install Linux apps, games, and Windows recipes"),
    ('name = "COSMIC Store"', 'name = "Zient Store"'),
    ("<name>COSMIC Store</name>", "<name>Zient Store</name>"),
]


def apply_branding_to_file(path: Path) -> bool:
    """Apply safe Zient Store branding replacements to a single text file."""
    original = path.read_text(encoding="utf-8", errors="ignore")
    updated = original

    for old, new in REPLACEMENTS:
        updated = updated.replace(old, new)

    if path.suffix == ".desktop":
        if "Name[ar]=" not in updated and "Name=Zient Store" in updated:
            updated = updated.replace(
                "Name=Zient Store",
                "Name=Zient Store\nName[ar]=متجر زينت",
                1,
            )
        if re.search(r"^Exec=cosmic-store", updated, flags=re.MULTILINE):
            updated = re.sub(
                r"^Exec=cosmic-store",
                "Exec=zient-store",
                updated,
                flags=re.MULTILINE,
            )

    if updated != original:
        path.write_text(updated, encoding="utf-8")
        return True
    return False


def apply_branding(repo_dir: Path) -> list[Path]:
    """Scan a cosmic-store checkout and rebrand desktop/metainfo/manifest strings."""
    candidates: list[Path] = []
    for pattern in ("**/*.desktop", "**/*.metainfo.xml", "**/*.appdata.xml"):
        candidates.extend(repo_dir.glob(pattern))

    changed: list[Path] = []
    for file_path in sorted(set(candidates)):
        if ".git" in file_path.parts or "target" in file_path.parts:
            continue
        if apply_branding_to_file(file_path):
            changed.append(file_path)
    return changed


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Rebrand a cosmic-store checkout as Zient Store.")
    parser.add_argument("repo_dir", type=Path, help="Path to the cloned pop-os/cosmic-store directory.")
    args = parser.parse_args(argv)

    if not args.repo_dir.exists():
        raise SystemExit(f"ERROR: Directory not found: {args.repo_dir}")

    changed = apply_branding(args.repo_dir)
    print(f"[Zient Store] Rebranded {len(changed)} file(s).")
    for p in changed:
        print(f"  - {p}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
