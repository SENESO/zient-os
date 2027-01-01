"""Frameless frosted-glass GTK4 + libadwaita floating Spotlight overlay for Zient OS."""

from __future__ import annotations

import shlex
import subprocess
import sys
import webbrowser

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gdk, Gio, Gtk  # noqa: E402

from .search_engine import SpotlightResult, scan_desktop_apps, search_spotlight

SPOTLIGHT_CSS = b"""
window.spotlight-win {
    background: rgba(15, 23, 42, 0.88);
    border: 1px solid rgba(255, 255, 255, 0.16);
    border-radius: 18px;
}
entry.spotlight-entry {
    font-size: 20px;
    padding: 12px 16px;
    background: transparent;
    border: none;
    box-shadow: none;
}
"""


class ZientSpotlightApp(Adw.Application):
    def __init__(self) -> None:
        super().__init__(
            application_id="org.zient.Spotlight",
            flags=Gio.ApplicationFlags.DEFAULT_FLAGS,
        )
        self.apps = scan_desktop_apps()
        self.current_results: list[SpotlightResult] = []

    def do_activate(self) -> None:
        provider = Gtk.CssProvider()
        provider.load_from_data(SPOTLIGHT_CSS)
        Gtk.StyleContext.add_provider_for_display(
            Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

        win = Adw.ApplicationWindow(application=self, title="Zient Spotlight")
        win.set_default_size(660, 420)
        win.add_css_class("spotlight-win")
        win.set_decorated(False)

        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8, margin_top=14, margin_bottom=14, margin_start=16, margin_end=16)

        search_entry = Gtk.SearchEntry(placeholder_text="Zient Spotlight — Apps, math, actions, web…")
        search_entry.add_css_class("spotlight-entry")
        outer.append(search_entry)
        outer.append(Gtk.Separator())

        listbox = Gtk.ListBox(selection_mode=Gtk.SelectionMode.SINGLE, css_classes=["navigation-sidebar"])
        scrolled = Gtk.ScrolledWindow(vexpand=True, child=listbox)
        outer.append(scrolled)

        def populate(query: str) -> None:
            while (child := listbox.get_first_child()) is not None:
                listbox.remove(child)
            self.current_results = search_spotlight(query, apps=self.apps)
            for res in self.current_results:
                row = Gtk.ListBoxRow()
                hbox = Gtk.Box(spacing=12, margin_top=8, margin_bottom=8, margin_start=10, margin_end=10)
                hbox.append(Gtk.Image.new_from_icon_name(res.icon))
                vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
                vbox.append(Gtk.Label(label=res.title, xalign=0, css_classes=["heading"]))
                vbox.append(Gtk.Label(label=res.subtitle, xalign=0, css_classes=["dim-label", "caption"]))
                hbox.append(vbox)
                row.set_child(hbox)
                listbox.append(row)
            first = listbox.get_row_at_index(0)
            if first:
                listbox.select_row(first)

        def activate_result(res: SpotlightResult) -> None:
            if res.kind == "web":
                webbrowser.open(res.payload)
            elif res.kind == "math":
                clipboard = Gdk.Display.get_default().get_clipboard()
                clipboard.set(res.payload)
            else:
                try:
                    subprocess.Popen(shlex.split(res.payload))
                except Exception:
                    pass
            win.close()

        search_entry.connect("search-changed", lambda e: populate(e.get_text()))
        search_entry.connect("activate", lambda _e: activate_result(self.current_results[0]) if self.current_results else None)
        listbox.connect("row-activated", lambda _lb, row: activate_result(self.current_results[row.get_index()]))

        key_ctrl = Gtk.EventControllerKey()
        key_ctrl.connect("key-pressed", lambda _c, keyval, _code, _state: win.close() if keyval == Gdk.KEY_Escape else False)
        win.add_controller(key_ctrl)

        populate("")
        win.set_content(outer)
        win.present()
        search_entry.grab_focus()


def main() -> None:
    ZientSpotlightApp().run(sys.argv)


if __name__ == "__main__":
    main()
