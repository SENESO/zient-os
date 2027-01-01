"""Unit tests for Zient Bridge compatibility detection and prefix planning."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

BRIDGE_DIR = Path(__file__).resolve().parent.parent
if str(BRIDGE_DIR) not in sys.path:
    sys.path.insert(0, str(BRIDGE_DIR))

from zient_bridge.auto_launch import auto_launch, decide_launch_action
from zient_bridge.compatibility import check_compatibility
from zient_bridge.prefix_manager import build_install_plan, execute_install_plan, slugify_app_name
from zient_bridge.shortcut import build_desktop_entry, detect_mime_types, find_installed_executables
from zient_bridge.vm_helper import check_vm_readiness


class TestZientBridge(unittest.TestCase):
    def test_slugify_app_name(self) -> None:
        self.assertEqual(slugify_app_name("Notepad++ Setup 8.6.exe"), "notepad-setup-8-6")
        self.assertEqual(slugify_app_name("!!!.exe"), "windows-app")

    def test_known_excellent_app(self) -> None:
        report = check_compatibility("npp.8.6.9.Installer.x64.exe")
        self.assertEqual(report.status, "excellent")
        self.assertEqual(report.matched_entry, "Notepad++")

    def test_anticheat_honest_warning(self) -> None:
        report = check_compatibility("Install VALORANT.exe")
        self.assertEqual(report.status, "unsupported_anticheat")
        self.assertIn("Vanguard", report.summary)

    def test_native_alternative_suggested(self) -> None:
        report = check_compatibility("SteamSetup.exe")
        self.assertEqual(report.status, "native_recommended")
        self.assertIsNotNone(report.native_alternative)

    def test_msi_install_plan_dry_run(self) -> None:
        report = check_compatibility("MyBusinessApp.msi")
        plan = build_install_plan("MyBusinessApp.msi", report, prefixes_root=Path("/tmp/zient-test"))
        self.assertEqual(plan.commands[-1][0], "msiexec")
        ok, message = execute_install_plan(plan, dry_run=True)
        self.assertTrue(ok)
        self.assertIn("DRY-RUN", message)

    def test_unsupported_extension(self) -> None:
        report = check_compatibility("archive.tar.gz")
        self.assertEqual(report.status, "unknown")

    def test_desktop_shortcut_generation(self) -> None:
        report = check_compatibility("npp.8.6.9.Installer.x64.exe")
        plan = build_install_plan("npp.8.6.9.Installer.x64.exe", report, prefixes_root=Path("/tmp/zient-test"))
        entry = build_desktop_entry(plan, mime_types=("text/plain",))
        self.assertIn("[Desktop Entry]", entry)
        self.assertIn("Name=Notepad++", entry)
        self.assertIn("zient-win-open", entry)
        self.assertIn("%f", entry)
        self.assertIn("MimeType=text/plain;", entry)

    def test_detect_winrar_mime_types(self) -> None:
        mimes = detect_mime_types("winrar-x64-730", "winrar-x64-730")
        self.assertIn("application/vnd.rar", mimes)

    def test_vm_readiness_report(self) -> None:
        report = check_vm_readiness()
        self.assertGreaterEqual(report.recommended_ram_mb, 4096)
        self.assertGreaterEqual(len(report.next_steps), 1)

    def test_silent_auto_launch_decisions(self) -> None:
        self.assertEqual(decide_launch_action(check_compatibility("npp.8.6.9.Installer.x64.exe")), "auto_run")
        self.assertEqual(decide_launch_action(check_compatibility("SomeTool.exe")), "auto_run")
        self.assertEqual(decide_launch_action(check_compatibility("Install VALORANT.exe")), "show_dialog")
        self.assertEqual(auto_launch("SomeTool.exe", dry_run=True), 0)
        self.assertEqual(auto_launch("Install VALORANT.exe", dry_run=True), 2)

    def test_find_installed_executables_skips_uninstallers(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as tmp:
            prefix = Path(tmp)
            app_dir = prefix / "drive_c" / "Program Files" / "MyApp"
            app_dir.mkdir(parents=True)
            real_exe = app_dir / "MyApp.exe"
            uninst = app_dir / "unins000.exe"
            real_exe.write_bytes(b"MZ" + b"0" * 100)
            uninst.write_bytes(b"MZ" + b"0" * 100)

            found = find_installed_executables(prefix)
            self.assertEqual(found, [real_exe])


if __name__ == "__main__":
    unittest.main()
