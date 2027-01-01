"""Unit tests for Zient Control Center, Store catalog, and system summary."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
CENTER_DIR = REPO_ROOT / "zient-center"
if str(CENTER_DIR) not in sys.path:
    sys.path.insert(0, str(CENTER_DIR))

from zient_center.appearance import AppearanceConfig, load_appearance, save_appearance
from zient_center.store_catalog import filter_catalog, load_catalog
from zient_center.system_info import collect_system_summary, run_quick_action


class TestZientCenter(unittest.TestCase):
    def test_catalog_loads_and_filters(self) -> None:
        apps = load_catalog()
        self.assertGreaterEqual(len(apps), 10)
        gaming = filter_catalog(apps, category="Gaming")
        self.assertGreaterEqual(len(gaming), 2)
        steam = filter_catalog(apps, query="steam")
        self.assertTrue(any(a.id == "steam" for a in steam))

    def test_install_command_formats(self) -> None:
        apps = load_catalog()
        by_id = {a.id: a for a in apps}
        self.assertEqual(by_id["steam"].install_command[0], "flatpak")
        self.assertEqual(by_id["gparted"].install_command[0], "pkexec")
        self.assertEqual(by_id["npp-recipe"].install_command[0], "zient-bridge-gui")
        self.assertEqual(by_id["artcraft-launcher"].install_command[0], "xdg-open")

    def test_system_summary_safe(self) -> None:
        summary = collect_system_summary(REPO_ROOT)
        self.assertGreater(summary.cpu_cores, 0)
        self.assertGreaterEqual(summary.disk_free_gb, 0.0)

    def test_unknown_action_rejected(self) -> None:
        ok, msg = run_quick_action("nonexistent_action")
        self.assertFalse(ok)
        self.assertIn("Unknown action", msg)

    def test_appearance_auto_mode_and_persistence(self) -> None:
        import tempfile

        cfg = AppearanceConfig(mode="auto", accent_name="Cyan", dock_position="bottom")
        self.assertEqual(cfg.resolved_mode(hour=10), "light")
        self.assertEqual(cfg.resolved_mode(hour=22), "dark")
        self.assertEqual(cfg.accent_hex, "#06B6D4")

        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "appearance.json"
            save_appearance(cfg, path)
            loaded = load_appearance(path)
            self.assertEqual(loaded.mode, "auto")
            self.assertEqual(loaded.accent_name, "Cyan")


if __name__ == "__main__":
    unittest.main()
