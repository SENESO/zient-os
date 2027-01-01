"""Native GTK4 + libadwaita GUI for Zient Bridge (Windows .exe / .msi installer)."""

from __future__ import annotations

import sys
import threading
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gio, GLib, Gtk  # noqa: E402

from .compatibility import CompatibilityReport, check_compatibility
from .prefix_manager import build_install_plan, execute_install_plan

STATUS_LABELS = {
    "native_recommended": "Native Alternative Recommended",
    "excellent": "Excellent Compatibility",
    "good": "Good — Isolated Prefix Ready",
    "needs_vm": "Needs Windows VM (WinApps / KVM)",
    "unsupported_anticheat": "Blocked by Kernel Anti-Cheat",
    "unknown": "Unsupported File Type",
}


class ZientBridgeWindow(Adw.ApplicationWindow):
    def __init__(self, app: Adw.Application, initial_file: str | None = None) -> None:
        super().__init__(application=app, title="Zient Bridge")
        self.set_default_size(640, 480)
        self.selected_path: str = initial_file or ""

        header = Adw.HeaderBar()
        header.set_title_widget(Adw.WindowTitle(title="Zient Bridge", subtitle="Windows Apps & Games"))

        toolbar = Adw.ToolbarView()
        toolbar.add_top_bar(header)

        page = Adw.PreferencesPage()
        file_group = Adw.PreferencesGroup(
            title="Windows Installer (.exe / .msi)",
            description="Double-click any Windows installer to check compatibility and install in an isolated prefix.",
        )

        self.file_row = Adw.ActionRow(
            title="No file selected",
            subtitle="Choose a .exe or .msi file to begin",
        )
        self.file_row.add_prefix(Gtk.Image.new_from_icon_name("application-x-executable-symbolic"))
        browse_btn = Gtk.Button(label="Choose…", valign=Gtk.Align.CENTER, css_classes=["pill"])
        browse_btn.connect("clicked", self._on_browse)
        self.file_row.add_suffix(browse_btn)
        file_group.add(self.file_row)
        page.add(file_group)

        report_group = Adw.PreferencesGroup(title="Compatibility Report")
        self.status_row = Adw.ActionRow(title="Ready", subtitle="Select a file to inspect compatibility.")
        self.status_row.add_prefix(Gtk.Image.new_from_icon_name("emblem-system-symbolic"))
        report_group.add(self.status_row)

        self.alt_row = Adw.ActionRow(title="Native Alternative", subtitle="—")
        self.alt_row.set_visible(False)
        report_group.add(self.alt_row)
        page.add(report_group)

        actions_group = Adw.PreferencesGroup()
        self.install_btn = Gtk.Button(
            label="Install with Zient Bridge",
            css_classes=["suggested-action", "pill"],
            halign=Gtk.Align.END,
        )
        self.install_btn.set_sensitive(False)
        self.install_btn.connect("clicked", self._on_install)
        actions_group.add(self.install_btn)
        page.add(actions_group)

        toolbar.set_content(page)
        self.set_content(toolbar)

        if self.selected_path:
            self._load_report(self.selected_path)

    def _on_browse(self, _btn: Gtk.Button) -> None:
        dialog = Gtk.FileDialog(title="Choose Windows Installer")
        filt = Gtk.FileFilter()
        filt.set_name("Windows Installers (*.exe, *.msi)")
        filt.add_pattern("*.exe")
        filt.add_pattern("*.msi")
        filters = Gio.ListStore.new(Gtk.FileFilter)
        filters.append(filt)
        dialog.set_filters(filters)
        dialog.open(self, None, self._on_file_chosen)

    def _on_file_chosen(self, dialog: Gtk.FileDialog, result: Gio.AsyncResult) -> None:
        try:
            gfile = dialog.open_finish(result)
            if gfile and gfile.get_path():
                self._load_report(gfile.get_path())
        except Exception:
            pass

    def _load_report(self, path: str) -> None:
        self.selected_path = path
        p = Path(path)
        self.file_row.set_title(p.name)
        self.file_row.set_subtitle(str(p.parent))

        report: CompatibilityReport = check_compatibility(path)
        self.status_row.set_title(STATUS_LABELS.get(report.status, report.status))
        self.status_row.set_subtitle(report.summary)

        if report.native_alternative:
            self.alt_row.set_subtitle(report.native_alternative)
            self.alt_row.set_visible(True)
        else:
            self.alt_row.set_visible(False)

        self.install_btn.set_sensitive(report.status not in {"unknown", "unsupported_anticheat"})

    def _on_install(self, _btn: Gtk.Button) -> None:
        if not self.selected_path:
            return
        self.install_btn.set_sensitive(False)
        report = check_compatibility(self.selected_path)
        plan = build_install_plan(Path(self.selected_path), report)

        def worker() -> None:
            ok, msg = execute_install_plan(plan, dry_run=False)
            GLib.idle_add(self._finish_install, ok, msg)

        threading.Thread(target=worker, daemon=True).start()

    def _finish_install(self, ok: bool, msg: str) -> None:
        self.install_btn.set_sensitive(True)
        dialog = Adw.AlertDialog.new("Zient Bridge — Done" if ok else "Zient Bridge — Error", msg)
        dialog.add_response("ok", "OK")
        dialog.present(self)


class ZientBridgeApp(Adw.Application):
    def __init__(self, initial_file: str | None = None) -> None:
        super().__init__(
            application_id="org.zient.Bridge",
            flags=Gio.ApplicationFlags.DEFAULT_FLAGS,
        )
        self.initial_file = initial_file

    def do_activate(self) -> None:
        win = self.props.active_window
        if not win:
            win = ZientBridgeWindow(self, self.initial_file)
        win.present()


def launch_gtk_bridge(initial_file: str | None = None) -> None:
    app = ZientBridgeApp(initial_file)
    app.run([sys.argv[0]])


if __name__ == "__main__":
    launch_gtk_bridge(sys.argv[1] if len(sys.argv) > 1 else None)
