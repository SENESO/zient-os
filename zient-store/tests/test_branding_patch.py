"""Unit tests for the COSMIC Store -> Zient Store rebranding patcher."""

from __future__ import annotations

import importlib.util
import tempfile
import unittest
from pathlib import Path

PATCHER_PATH = Path(__file__).resolve().parent.parent / "patches" / "apply_branding.py"
spec = importlib.util.spec_from_file_location("apply_branding", PATCHER_PATH)
assert spec and spec.loader
apply_branding_mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(apply_branding_mod)


class TestStoreBrandingPatch(unittest.TestCase):
    def test_rebrands_desktop_and_metainfo_idempotently(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            desktop = root / "res" / "com.system76.CosmicStore.desktop"
            metainfo = root / "res" / "com.system76.CosmicStore.metainfo.xml"
            desktop.parent.mkdir(parents=True, exist_ok=True)

            desktop.write_text(
                "[Desktop Entry]\nName=COSMIC Store\nExec=cosmic-store %U\nType=Application\n",
                encoding="utf-8",
            )
            metainfo.write_text(
                "<component><name>COSMIC Store</name></component>\n",
                encoding="utf-8",
            )

            changed_first = apply_branding_mod.apply_branding(root)
            self.assertEqual(len(changed_first), 2)

            desktop_text = desktop.read_text(encoding="utf-8")
            self.assertIn("Name=Zient Store", desktop_text)
            self.assertIn("Name[ar]=متجر زينت", desktop_text)
            self.assertIn("Exec=zient-store %U", desktop_text)
            self.assertIn("<name>Zient Store</name>", metainfo.read_text(encoding="utf-8"))

            # Running a second time must be a no-op (idempotent)
            changed_second = apply_branding_mod.apply_branding(root)
            self.assertEqual(changed_second, [])


if __name__ == "__main__":
    unittest.main()
