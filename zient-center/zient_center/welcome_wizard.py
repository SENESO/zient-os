"""macOS 'Hello'-style Setup Assistant for Zient OS (native GTK4 + libadwaita)."""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gio, Gtk  # noqa: E402

from .appearance import AppearanceConfig, load_appearance, save_appearance


class ZientWelcomeApp(Adw.Application):
    def __init__(self) -> None:
        super().__init__(
            application_id="org.zient.Welcome",
            flags=Gio.ApplicationFlags.DEFAULT_FLAGS,
        )
        self.cfg = load_appearance()

    def do_activate(self) -> None:
        win = Adw.ApplicationWindow(application=self, title="Welcome to Zient OS")
        win.set_default_size(680, 520)

        toolbar = Adw.ToolbarView()
        toolbar.add_top_bar(Adw.HeaderBar())

        stack = Gtk.Stack(
            hexpand=True,
            vexpand=True,
            transition_type=Gtk.StackTransitionType.SLIDE_LEFT_RIGHT,
            transition_duration=280,
        )

        # Slide 1: Hello
        s1 = Adw.StatusPage(
            title="Welcome to Zient OS",
            description="Windows compatibility, macOS polish, and Linux power — zero terminal required.",
        )
        logo_path = Path("/usr/share/pixmaps/zient-logo.png")
        if logo_path.exists():
            pic = Gtk.Picture.new_for_filename(str(logo_path))
            pic.set_size_request(128, 128)
            pic.set_halign(Gtk.Align.CENTER)
            s1.set_paintable(pic.get_paintable())
        else:
            s1.set_icon_name("computer-symbolic")
        stack.add_named(s1, "p0")

        # Slide 2: Appearance
        s2 = Adw.PreferencesPage()
        g2 = Adw.PreferencesGroup(title="Choose Your Look", description="Switch anytime from Zient Control Center.")
        mode_row = Adw.ComboRow(
            title="Appearance Mode",
            model=Gtk.StringList.new(["Dark", "Light", "Auto (Day/Night)"]),
        )
        g2.add(mode_row)
        s2.add(g2)
        stack.add_named(s2, "p1")

        # Slide 3: Ready
        s3 = Adw.StatusPage(
            icon_name="emblem-ok-symbolic",
            title="You’re All Set!",
            description="Double-click .exe, .msi, .deb, .flatpakref, or .AppImage files anytime — Zient handles the rest.",
        )
        finish_btn = Gtk.Button(label="Get Started", css_classes=["suggested-action", "pill"], halign=Gtk.Align.CENTER)

        def on_finish(_b: Gtk.Button) -> None:
            modes = ["dark", "light", "auto"]
            self.cfg = AppearanceConfig(mode=modes[mode_row.get_selected()])
            save_appearance(self.cfg)
            resolved = self.cfg.resolved_mode()
            subprocess.run(
                ["gsettings", "set", "org.gnome.desktop.interface", "color-scheme",
                 "prefer-dark" if resolved == "dark" else "prefer-light"],
                check=False,
            )
            win.close()

        finish_btn.connect("clicked", on_finish)
        s3.set_child(finish_btn)
        stack.add_named(s3, "p2")
        stack.set_visible_child_name("p0")

        pages = ["p0", "p1", "p2"]
        idx = [0]
        nav = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, halign=Gtk.Align.CENTER, spacing=12, margin_top=10, margin_bottom=18)
        back_btn = Gtk.Button(label="Back", css_classes=["pill"])
        next_btn = Gtk.Button(label="Continue", css_classes=["suggested-action", "pill"])

        def update_nav() -> None:
            stack.set_visible_child_name(pages[idx[0]])
            back_btn.set_sensitive(idx[0] > 0)
            next_btn.set_visible(idx[0] < 2)

        def go_back(_b: Gtk.Button) -> None:
            if idx[0] > 0:
                idx[0] -= 1
                update_nav()

        def go_next(_b: Gtk.Button) -> None:
            if idx[0] < 2:
                idx[0] += 1
                update_nav()

        back_btn.connect("clicked", go_back)
        next_btn.connect("clicked", go_next)
        update_nav()
        nav.append(back_btn)
        nav.append(next_btn)

        root_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        root_box.append(stack)
        root_box.append(nav)
        toolbar.set_content(root_box)
        win.set_content(toolbar)
        win.present()


def main() -> None:
    ZientWelcomeApp().run(sys.argv)


if __name__ == "__main__":
    main()
