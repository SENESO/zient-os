"""Native GTK4 + libadwaita Control Center for Zient OS (matches macOS / WhiteSur perfectly)."""

from __future__ import annotations

import shutil
import subprocess
import sys
import webbrowser

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gio, Gtk  # noqa: E402

from .appearance import ACCENT_COLORS, AppearanceConfig, load_appearance, save_appearance
from .store_catalog import StoreApp, filter_catalog, load_catalog
from .system_info import collect_system_summary, run_quick_action


class ZientControlCenterApp(Adw.Application):
    def __init__(self) -> None:
        super().__init__(
            application_id="org.zient.ControlCenter",
            flags=Gio.ApplicationFlags.DEFAULT_FLAGS,
        )
        self.all_apps: list[StoreApp] = load_catalog()
        self.cfg: AppearanceConfig = load_appearance()

    def do_activate(self) -> None:
        win = self.props.active_window
        if win:
            win.present()
            return

        win = Adw.ApplicationWindow(application=self, title="Zient Control Center")
        win.set_default_size(900, 600)

        self.stack = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE)
        self.stack.add_named(self._build_home_page(), "home")
        self.stack.add_named(self._build_store_page(), "store")
        self.stack.add_named(self._build_appearance_page(), "appearance")
        self.stack.add_named(self._build_about_page(), "about")

        # macOS-style sidebar (Adw.NavigationSplitView)
        sidebar_list = Gtk.ListBox(css_classes=["navigation-sidebar"])
        sidebar_list.set_selection_mode(Gtk.SelectionMode.SINGLE)
        nav_items = [
            ("home", "Home", "go-home-symbolic"),
            ("store", "Zient Store", "system-software-install-symbolic"),
            ("appearance", "Appearance", "applications-graphics-symbolic"),
            ("about", "About Zient OS", "help-about-symbolic"),
        ]
        for page_id, label, icon_name in nav_items:
            row = Gtk.ListBoxRow()
            row.page_id = page_id  # type: ignore[attr-defined]
            box = Gtk.Box(spacing=12, margin_top=8, margin_bottom=8, margin_start=10, margin_end=10)
            box.append(Gtk.Image.new_from_icon_name(icon_name))
            box.append(Gtk.Label(label=label, xalign=0))
            row.set_child(box)
            sidebar_list.append(row)

        def on_row_selected(_lb: Gtk.ListBox, row: Gtk.ListBoxRow | None) -> None:
            if row is not None:
                self.stack.set_visible_child_name(row.page_id)  # type: ignore[attr-defined]

        sidebar_list.connect("row-selected", on_row_selected)
        sidebar_list.select_row(sidebar_list.get_row_at_index(0))

        sidebar_toolbar = Adw.ToolbarView()
        sidebar_header = Adw.HeaderBar()
        sidebar_header.set_title_widget(Adw.WindowTitle(title="Zient OS"))
        sidebar_toolbar.add_top_bar(sidebar_header)
        sidebar_toolbar.set_content(Gtk.ScrolledWindow(child=sidebar_list))

        content_toolbar = Adw.ToolbarView()
        content_header = Adw.HeaderBar()
        content_toolbar.add_top_bar(content_header)
        content_toolbar.set_content(self.stack)

        split = Adw.NavigationSplitView()
        split.set_sidebar(Adw.NavigationPage.new(sidebar_toolbar, "Zient OS"))
        split.set_content(Adw.NavigationPage.new(content_toolbar, "Control Center"))
        split.set_min_sidebar_width(220)
        split.set_max_sidebar_width(260)

        win.set_content(split)
        win.present()

    def _notify(self, message: str) -> None:
        dialog = Adw.AlertDialog.new("Zient OS", message)
        dialog.add_response("ok", "OK")
        dialog.present(self.props.active_window)

    def _action_row(
        self, title: str, subtitle: str, icon_name: str, button_label: str, callback
    ) -> Adw.ActionRow:
        row = Adw.ActionRow(title=title, subtitle=subtitle)
        row.add_prefix(Gtk.Image.new_from_icon_name(icon_name))
        btn = Gtk.Button(label=button_label, valign=Gtk.Align.CENTER, css_classes=["suggested-action", "pill"])
        btn.connect("clicked", lambda _b: callback())
        row.add_suffix(btn)
        return row

    def _build_home_page(self) -> Gtk.Widget:
        page = Adw.PreferencesPage(title="Home")

        welcome = Adw.PreferencesGroup(
            title="Welcome to Zient OS",
            description="Windows compatibility, macOS simplicity, and Linux power — zero terminal required.",
        )
        welcome.add(
            self._action_row(
                "Zient Store",
                "Install native Linux apps, games, and the ArtCraft creative suite.",
                "system-software-install-symbolic",
                "Open",
                lambda: self.stack.set_visible_child_name("store"),
            )
        )
        welcome.add(
            self._action_row(
                "Zient Bridge",
                "Run Windows .exe and .msi apps & games with automatic compatibility checks.",
                "application-x-executable-symbolic",
                "Launch",
                lambda: self._run_action("open_bridge"),
            )
        )
        page.add(welcome)

        system = Adw.PreferencesGroup(title="System & Recovery")
        system.add(
            self._action_row(
                "Restore Points",
                "Create a full system snapshot before updates or major changes.",
                "document-revert-symbolic",
                "Snapshot",
                lambda: self._run_action("create_snapshot"),
            )
        )
        system.add(
            self._action_row(
                "Disk & Dual Boot",
                "Check Windows Dual Boot status or manage partitions visually.",
                "drive-harddisk-symbolic",
                "Check",
                lambda: self._run_action("check_dualboot"),
            )
        )
        system.add(
            self._action_row(
                "Partition Manager",
                "Create, delete, resize, or format ext4, btrfs, NTFS, and FAT32 drives.",
                "drive-multidisk-symbolic",
                "GParted",
                lambda: self._run_action("open_partitions"),
            )
        )
        page.add(system)
        return page

    def _run_action(self, action: str) -> None:
        ok, msg = run_quick_action(action)
        if not ok or action in {"check_dualboot", "create_snapshot"}:
            self._notify(msg)

    def _build_store_page(self) -> Gtk.Widget:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, margin_top=16, margin_bottom=16, margin_start=20, margin_end=20)
        search = Gtk.SearchEntry(placeholder_text="Search apps, games, ArtCraft, Windows tools…")
        box.append(search)

        group = Adw.PreferencesGroup(title="Curated Apps & Recipes")
        rows_holder: list[Adw.ActionRow] = []

        def populate(query: str = "") -> None:
            for old in rows_holder:
                group.remove(old)
            rows_holder.clear()
            for app in filter_catalog(self.all_apps, query=query):
                row = self._action_row(
                    f"{app.name}  [{app.source_type.upper()}]",
                    app.description,
                    "package-x-generic-symbolic",
                    "Open" if app.source_type == "web" else "Install",
                    lambda a=app: self._install_app(a),
                )
                group.add(row)
                rows_holder.append(row)

        populate()
        search.connect("search-changed", lambda entry: populate(entry.get_text()))

        scrolled = Gtk.ScrolledWindow(vexpand=True)
        clamp = Adw.Clamp(maximum_size=760, child=group)
        scrolled.set_child(clamp)
        box.append(scrolled)
        return box

    def _install_app(self, app: StoreApp) -> None:
        if app.source_type == "web":
            webbrowser.open(app.install_ref)
            return
        cmd = app.install_command
        if shutil.which(cmd[0]) is None:
            self._notify(f"Command unavailable: {cmd[0]}")
            return
        subprocess.Popen(cmd)
        self._notify(f"Started installing {app.name}.")

    def _build_appearance_page(self) -> Gtk.Widget:
        page = Adw.PreferencesPage(title="Appearance")
        group = Adw.PreferencesGroup(
            title="Style & Theme",
            description="macOS-style Light, Dark, and Auto appearance settings.",
        )

        modes = ["light", "dark", "auto"]
        mode_row = Adw.ComboRow(
            title="Appearance Mode",
            subtitle="Switch between Light, Dark, or Auto (Day/Night)",
            model=Gtk.StringList.new(["Light", "Dark", "Auto (Day/Night)"]),
        )
        mode_row.set_selected(modes.index(self.cfg.mode) if self.cfg.mode in modes else 1)
        group.add(mode_row)

        accents = list(ACCENT_COLORS.keys())
        accent_row = Adw.ComboRow(title="Accent Color", model=Gtk.StringList.new(accents))
        accent_row.set_selected(accents.index(self.cfg.accent_name) if self.cfg.accent_name in accents else 0)
        group.add(accent_row)

        docks = ["bottom", "left", "right"]
        dock_row = Adw.ComboRow(title="Dock Position", model=Gtk.StringList.new(["Bottom", "Left", "Right"]))
        dock_row.set_selected(docks.index(self.cfg.dock_position) if self.cfg.dock_position in docks else 0)
        group.add(dock_row)

        scroll_row = Adw.SwitchRow(
            title="Natural Scrolling",
            subtitle="macOS trackpad scroll direction",
            active=self.cfg.natural_scrolling,
        )
        group.add(scroll_row)
        page.add(group)

        save_group = Adw.PreferencesGroup()
        save_btn = Gtk.Button(label="Apply & Save", css_classes=["suggested-action", "pill"], halign=Gtk.Align.END)

        def on_save(_b: Gtk.Button) -> None:
            self.cfg = AppearanceConfig(
                mode=modes[mode_row.get_selected()],
                accent_name=accents[accent_row.get_selected()],
                dock_position=docks[dock_row.get_selected()],
                natural_scrolling=scroll_row.get_active(),
            )
            save_appearance(self.cfg)
            style_mgr = Adw.StyleManager.get_default()
            resolved = self.cfg.resolved_mode()
            style_mgr.set_color_scheme(
                Adw.ColorScheme.FORCE_DARK if resolved == "dark" else Adw.ColorScheme.FORCE_LIGHT
            )
            if shutil.which("zient-theme-switch"):
                subprocess.run(["zient-theme-switch", self.cfg.mode], check=False)
            else:
                subprocess.run(
                    ["gsettings", "set", "org.gnome.desktop.interface", "color-scheme",
                     "prefer-dark" if resolved == "dark" else "prefer-light"],
                    check=False,
                )
            subprocess.run(
                ["gsettings", "set", "org.gnome.shell.extensions.dash-to-dock", "dock-position",
                 self.cfg.dock_position.upper()],
                check=False,
            )
            subprocess.run(
                ["gsettings", "set", "org.gnome.desktop.peripherals.touchpad", "natural-scroll",
                 "true" if self.cfg.natural_scrolling else "false"],
                check=False,
            )
            self._notify(f"Saved! Active mode: {resolved.title()} · Accent: {self.cfg.accent_name}")

        save_btn.connect("clicked", on_save)
        save_group.add(save_btn)
        page.add(save_group)
        return page

    def _build_about_page(self) -> Gtk.Widget:
        page = Adw.PreferencesPage(title="About")
        summary = collect_system_summary()
        group = Adw.PreferencesGroup(title="System Overview")
        for label, value in [
            ("Operating System", summary.os_name),
            ("Kernel", summary.kernel),
            ("Architecture", summary.architecture),
            ("CPU Cores", str(summary.cpu_cores)),
            ("Free Disk Space", f"{summary.disk_free_gb} GB"),
            ("Dual Boot Status", summary.dual_boot_status),
            ("Flatpak Store", "Ready" if summary.flatpak_available else "Not installed"),
            ("Wine / Zient Bridge", "Ready" if summary.wine_available else "Not installed"),
            ("Timeshift Snapshots", "Ready" if summary.timeshift_available else "Not installed"),
        ]:
            row = Adw.ActionRow(title=label)
            row.add_suffix(Gtk.Label(label=value, css_classes=["dim-label"]))
            group.add(row)
        page.add(group)
        return page


def launch_gtk_center() -> None:
    app = ZientControlCenterApp()
    app.run(sys.argv)


if __name__ == "__main__":
    launch_gtk_center()
