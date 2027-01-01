"""Native GTK4 + libadwaita floating Glass Notch companion (Zient Island)."""

from __future__ import annotations

import shutil
import subprocess
import sys
import threading

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gdk, Gio, GLib, Gtk  # noqa: E402

from .prayer import PRAYER_ORDER, PrayerSchedule, compute_next_prayer, fetch_prayer_times
from .system_stats import collect_stats

ISLAND_CSS = b"""
window.zient-island-win {
    background: rgba(15, 23, 42, 0.90);
    border: 1px solid rgba(255, 255, 255, 0.16);
    border-radius: 24px;
}
.island-hero {
    font-size: 28px;
    font-weight: 700;
}
"""


class ZientIslandApp(Adw.Application):
    def __init__(self) -> None:
        super().__init__(
            application_id="org.zient.Island",
            flags=Gio.ApplicationFlags.DEFAULT_FLAGS,
        )
        self.schedule: PrayerSchedule | None = None
        self.timer_seconds: int = 25 * 60
        self.timer_running: bool = False

    def do_activate(self) -> None:
        win = self.props.active_window
        if win:
            win.present()
            return

        provider = Gtk.CssProvider()
        provider.load_from_data(ISLAND_CSS)
        Gtk.StyleContext.add_provider_for_display(
            Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

        win = Adw.ApplicationWindow(application=self, title="Zient Island")
        win.set_default_size(460, 420)
        win.add_css_class("zient-island-win")

        toolbar = Adw.ToolbarView()
        header = Adw.HeaderBar()
        stack = Gtk.Stack(transition_type=Gtk.StackTransitionType.SLIDE_LEFT_RIGHT)
        switcher = Adw.ViewSwitcherTitle(stack=stack, title="Zient Island")
        header.set_title_widget(switcher)
        toolbar.add_top_bar(header)

        # --- Tab 1: Prayer Times ---
        prayer_page = Adw.PreferencesPage()
        self.next_group = Adw.PreferencesGroup(title="Next Prayer", description="Cairo, Egypt (Aladhan API)")
        self.next_row = Adw.ActionRow(title="Loading prayer times…", subtitle="Fetching today’s schedule")
        self.next_group.add(self.next_row)
        prayer_page.add(self.next_group)

        self.times_group = Adw.PreferencesGroup(title="Today’s Schedule")
        self.time_labels: dict[str, Gtk.Label] = {}
        for name in PRAYER_ORDER:
            row = Adw.ActionRow(title=name)
            lbl = Gtk.Label(label="--:--", css_classes=["dim-label"])
            row.add_suffix(lbl)
            self.times_group.add(row)
            self.time_labels[name] = lbl
        prayer_page.add(self.times_group)
        stack.add_titled_with_icon(prayer_page, "prayer", "Prayer", "weather-clear-night-symbolic")

        # --- Tab 2: Live CPU / RAM / Disk ---
        stats_page = Adw.PreferencesPage()
        sg = Adw.PreferencesGroup(title="Live System Monitor")
        self.cpu_bar = Gtk.ProgressBar(show_text=True, valign=Gtk.Align.CENTER)
        self.ram_bar = Gtk.ProgressBar(show_text=True, valign=Gtk.Align.CENTER)
        self.disk_row = Adw.ActionRow(title="Free Disk Space", subtitle="—")
        for title, bar in [("CPU Usage", self.cpu_bar), ("Memory Usage", self.ram_bar)]:
            r = Adw.ActionRow(title=title)
            bar.set_size_request(180, -1)
            r.add_suffix(bar)
            sg.add(r)
        sg.add(self.disk_row)
        stats_page.add(sg)
        stack.add_titled_with_icon(stats_page, "stats", "Monitor", "utilities-system-monitor-symbolic")

        # --- Tab 3: Focus Timer & Quick Controls ---
        tools_page = Adw.PreferencesPage()
        tg = Adw.PreferencesGroup(title="Focus Timer (Pomodoro)")
        self.timer_label = Gtk.Label(label="25:00", css_classes=["island-hero"])
        trow = Adw.ActionRow(title="Session")
        trow.add_suffix(self.timer_label)
        tg.add(trow)

        btn_box = Gtk.Box(spacing=10, halign=Gtk.Align.END, margin_top=8)
        start_btn = Gtk.Button(label="Start / Pause", css_classes=["suggested-action", "pill"])
        reset_btn = Gtk.Button(label="Reset", css_classes=["pill"])
        start_btn.connect("clicked", lambda _b: setattr(self, "timer_running", not self.timer_running))

        def on_reset(_b: Gtk.Button) -> None:
            self.timer_running = False
            self.timer_seconds = 25 * 60
            self.timer_label.set_label("25:00")

        reset_btn.connect("clicked", on_reset)
        btn_box.append(reset_btn)
        btn_box.append(start_btn)
        tg.add(btn_box)
        tools_page.add(tg)

        qg = Adw.PreferencesGroup(title="Quick Actions")
        for label, cmd in [
            ("Switch Dark Mode", ["zient-theme-switch", "dark"]),
            ("Switch Light Mode", ["zient-theme-switch", "light"]),
            ("Open Zient Spotlight", ["zient-spotlight"]),
            ("Open Control Center", ["zient-center"]),
        ]:
            r = Adw.ActionRow(title=label)
            b = Gtk.Button(label="Run", valign=Gtk.Align.CENTER, css_classes=["pill"])
            b.connect("clicked", lambda _b, c=cmd: subprocess.Popen(c) if shutil.which(c[0]) else None)
            r.add_suffix(b)
            qg.add(r)
        tools_page.add(qg)
        stack.add_titled_with_icon(tools_page, "tools", "Tools", "preferences-system-symbolic")

        toolbar.set_content(stack)
        bottom = Adw.ViewSwitcherBar(stack=stack, reveal=True)
        toolbar.add_bottom_bar(bottom)
        win.set_content(toolbar)
        win.present()

        threading.Thread(target=self._load_prayers, daemon=True).start()
        GLib.timeout_add_seconds(1, self._tick)

    def _load_prayers(self) -> None:
        try:
            sched = fetch_prayer_times("Cairo", "Egypt")
            GLib.idle_add(self._apply_schedule, sched)
        except Exception:
            GLib.idle_add(self.next_row.set_title, "Offline — retry when connected")

    def _apply_schedule(self, sched: PrayerSchedule) -> None:
        self.schedule = sched
        for name, val in sched.timings.items():
            if name in self.time_labels:
                self.time_labels[name].set_label(val)
        self._update_next_prayer()

    def _update_next_prayer(self) -> None:
        if not self.schedule:
            return
        nxt = compute_next_prayer(self.schedule)
        self.next_row.set_title(f"{nxt.name} at {nxt.time_str}")
        self.next_row.set_subtitle(f"In {nxt.remaining_str} · {self.schedule.date_label}")

    def _tick(self) -> bool:
        stats = collect_stats()
        self.cpu_bar.set_fraction(min(1.0, stats.cpu_percent / 100.0))
        self.cpu_bar.set_text(f"{stats.cpu_percent:.0f}%")
        self.ram_bar.set_fraction(min(1.0, stats.ram_percent / 100.0))
        self.ram_bar.set_text(f"{stats.ram_used_gb:.1f} / {stats.ram_total_gb:.1f} GB")
        self.disk_row.set_subtitle(f"{stats.disk_free_gb:.1f} GB available")

        if self.timer_running and self.timer_seconds > 0:
            self.timer_seconds -= 1
            m, s = divmod(self.timer_seconds, 60)
            self.timer_label.set_label(f"{m:02d}:{s:02d}")
            if self.timer_seconds == 0:
                self.timer_running = False
                if shutil.which("notify-send"):
                    subprocess.run(["notify-send", "-a", "Zient Island", "Focus Timer Done!"], check=False)

        self._update_next_prayer()
        return True


def main() -> None:
    ZientIslandApp().run(sys.argv)


if __name__ == "__main__":
    main()
