"""Modern zero-terminal GUI for Zient Control Center & Welcome Hub."""

from __future__ import annotations

import shutil
import subprocess
import tkinter as tk
import webbrowser
from tkinter import messagebox, ttk

from .appearance import ACCENT_COLORS, AppearanceConfig, load_appearance, save_appearance
from .store_catalog import StoreApp, filter_catalog, load_catalog
from .system_info import collect_system_summary, run_quick_action

BG = "#0F172A"
SURFACE = "#1E293B"
SURFACE_ALT = "#334155"
ACCENT = "#2563EB"
CYAN = "#06B6D4"
TEXT = "#F8FAFC"
MUTED = "#94A3B8"


def _make_card(parent: tk.Widget, title: str, body: str, btn_text: str, command) -> tk.Frame:
    card = tk.Frame(parent, bg=SURFACE, padx=16, pady=14)
    tk.Label(card, text=title, font=("Segoe UI", 12, "bold"), bg=SURFACE, fg=TEXT).pack(anchor="w")
    tk.Label(
        card,
        text=body,
        font=("Segoe UI", 9),
        bg=SURFACE,
        fg=MUTED,
        wraplength=240,
        justify="left",
    ).pack(anchor="w", pady=(6, 12))
    tk.Button(
        card,
        text=btn_text,
        command=command,
        bg=ACCENT,
        fg="#FFFFFF",
        relief="flat",
        padx=12,
        pady=6,
        font=("Segoe UI", 9, "bold"),
        cursor="hand2",
    ).pack(anchor="w")
    return card


def launch_center() -> None:
    # Prefer native GTK4/libadwaita UI on Linux (matches macOS/WhiteSur natively)
    try:
        from .gtk_app import launch_gtk_center

        launch_gtk_center()
        return
    except Exception:
        pass

    root = tk.Tk()
    root.title("Zient Control Center & Welcome")
    root.geometry("860x560")
    root.configure(bg=BG)

    style = ttk.Style()
    style.theme_use("clam")
    style.configure("TNotebook", background=BG, borderwidth=0)
    style.configure("TNotebook.Tab", background=SURFACE, foreground=TEXT, padding=[16, 8], font=("Segoe UI", 10, "bold"))
    style.map("TNotebook.Tab", background=[("selected", ACCENT)])

    header = tk.Frame(root, bg=BG, padx=24, pady=16)
    header.pack(fill="x")
    tk.Label(header, text="Zient OS", font=("Segoe UI", 22, "bold"), bg=BG, fg=TEXT).pack(side="left")
    tk.Label(
        header,
        text="  Windows simplicity · macOS polish · Linux power",
        font=("Segoe UI", 10),
        bg=BG,
        fg=CYAN,
    ).pack(side="left", pady=(8, 0))

    notebook = ttk.Notebook(root)
    notebook.pack(fill="both", expand=True, padx=24, pady=(0, 20))

    # --- Tab 1: Home / Quick Actions ---
    home = tk.Frame(notebook, bg=BG, padx=16, pady=16)
    notebook.add(home, text="Home")

    def trigger(action: str) -> None:
        ok, msg = run_quick_action(action)
        if ok:
            messagebox.showinfo("Zient OS", msg)
        else:
            messagebox.showwarning("Zient OS", msg)

    grid_frame = tk.Frame(home, bg=BG)
    grid_frame.pack(fill="both", expand=True)
    for col in range(3):
        grid_frame.columnconfigure(col, weight=1, uniform="cards")

    cards = [
        ("Zient Store", "Install native Linux apps, games, and Windows recipes in one click.", "Open Store", lambda: notebook.select(store_tab)),
        ("Zient Bridge", "Run Windows .exe and .msi apps & games with automatic compatibility checks.", "Open Bridge", lambda: trigger("open_bridge")),
        ("Restore Points", "Create or restore a full system snapshot before updates or changes.", "Create Snapshot", lambda: trigger("create_snapshot")),
        ("Disk & Dual Boot", "Inspect partitions, format drives, or verify Windows Dual Boot status.", "Check Dual Boot", lambda: trigger("check_dualboot")),
        ("System Settings", "Manage GPU drivers, displays, Wi-Fi, Bluetooth, audio, and printers.", "Open Settings", lambda: trigger("open_drivers")),
        ("Partition Manager", "Create, delete, resize, or format ext4 / btrfs / NTFS / FAT32 partitions.", "Open GParted", lambda: trigger("open_partitions")),
    ]
    for idx, (title, body, btn, cmd) in enumerate(cards):
        card = _make_card(grid_frame, title, body, btn, cmd)
        card.grid(row=idx // 3, column=idx % 3, sticky="nsew", padx=8, pady=8)

    # --- Tab 2: Zient Store ---
    store_tab = tk.Frame(notebook, bg=BG, padx=16, pady=16)
    notebook.add(store_tab, text="Zient Store")

    try:
        all_apps: list[StoreApp] = load_catalog()
    except Exception:
        all_apps = []

    categories = ["All"] + sorted({a.category for a in all_apps})
    search_var = tk.StringVar()
    cat_var = tk.StringVar(value="All")

    filter_bar = tk.Frame(store_tab, bg=BG)
    filter_bar.pack(fill="x", pady=(0, 12))
    tk.Entry(
        filter_bar,
        textvariable=search_var,
        bg=SURFACE,
        fg=TEXT,
        insertbackground=TEXT,
        relief="flat",
        font=("Segoe UI", 10),
    ).pack(side="left", fill="x", expand=True, ipady=6, padx=(0, 10))
    cat_menu = ttk.Combobox(filter_bar, textvariable=cat_var, values=categories, state="readonly", width=16)
    cat_menu.pack(side="right")

    listbox_frame = tk.Frame(store_tab, bg=SURFACE)
    listbox_frame.pack(fill="both", expand=True)
    app_list = tk.Listbox(
        listbox_frame,
        bg=SURFACE,
        fg=TEXT,
        selectbackground=ACCENT,
        borderwidth=0,
        highlightthickness=0,
        font=("Segoe UI", 10),
    )
    app_list.pack(fill="both", expand=True, padx=10, pady=10)

    current_apps: list[StoreApp] = []

    def refresh_store(*_args) -> None:
        nonlocal current_apps
        current_apps = filter_catalog(all_apps, query=search_var.get(), category=cat_var.get())
        app_list.delete(0, tk.END)
        for app in current_apps:
            app_list.insert(tk.END, f"[{app.source_type.upper()}]  {app.name}  —  {app.description}")

    def install_selected() -> None:
        sel = app_list.curselection()
        if not sel:
            messagebox.showwarning("Zient Store", "Select an app first.")
            return
        app = current_apps[sel[0]]
        if app.source_type == "web":
            webbrowser.open(app.install_ref)
            messagebox.showinfo("Zient Store", f"Opened official page for {app.name}:\n{app.install_ref}")
            return
        cmd = app.install_command
        if shutil.which(cmd[0]) is None:
            messagebox.showinfo(
                "Zient Store (Preview)",
                f"Ready to install '{app.name}' on Zient OS using:\n{' '.join(cmd)}",
            )
            return
        subprocess.Popen(cmd)
        messagebox.showinfo("Zient Store", f"Started installing {app.name}.")

    search_var.trace_add("write", refresh_store)
    cat_menu.bind("<<ComboboxSelected>>", refresh_store)
    refresh_store()

    tk.Button(
        store_tab,
        text="Install Selected App",
        command=install_selected,
        bg=ACCENT,
        fg="#FFFFFF",
        relief="flat",
        padx=16,
        pady=8,
        font=("Segoe UI", 10, "bold"),
    ).pack(anchor="e", pady=(12, 0))

    # --- Tab 3: Appearance (macOS Light / Dark / Auto + Accent) ---
    appearance_cfg: AppearanceConfig = load_appearance()
    appear_tab = tk.Frame(notebook, bg=BG, padx=20, pady=20)
    notebook.add(appear_tab, text="Appearance")

    mode_var = tk.StringVar(value=appearance_cfg.mode)
    accent_var = tk.StringVar(value=appearance_cfg.accent_name)
    dock_pos_var = tk.StringVar(value=appearance_cfg.dock_position)
    natural_scroll_var = tk.BooleanVar(value=appearance_cfg.natural_scrolling)

    appear_panel = tk.Frame(appear_tab, bg=SURFACE, padx=20, pady=18)
    appear_panel.pack(fill="x")

    tk.Label(appear_panel, text="Appearance Mode", bg=SURFACE, fg=TEXT, font=("Segoe UI", 11, "bold")).grid(
        row=0, column=0, sticky="w", pady=8, padx=(0, 24)
    )
    mode_row = tk.Frame(appear_panel, bg=SURFACE)
    mode_row.grid(row=0, column=1, sticky="w")
    for label, val in [("Light", "light"), ("Dark", "dark"), ("Auto (Day/Night)", "auto")]:
        tk.Radiobutton(
            mode_row,
            text=label,
            variable=mode_var,
            value=val,
            bg=SURFACE,
            fg=TEXT,
            selectcolor=BG,
            activebackground=SURFACE,
            activeforeground=CYAN,
            font=("Segoe UI", 10),
        ).pack(side="left", padx=(0, 14))

    tk.Label(appear_panel, text="Accent Color", bg=SURFACE, fg=TEXT, font=("Segoe UI", 11, "bold")).grid(
        row=1, column=0, sticky="w", pady=8, padx=(0, 24)
    )
    accent_box = ttk.Combobox(
        appear_panel, textvariable=accent_var, values=list(ACCENT_COLORS.keys()), state="readonly", width=18
    )
    accent_box.grid(row=1, column=1, sticky="w")

    tk.Label(appear_panel, text="Dock Position", bg=SURFACE, fg=TEXT, font=("Segoe UI", 11, "bold")).grid(
        row=2, column=0, sticky="w", pady=8, padx=(0, 24)
    )
    dock_box = ttk.Combobox(
        appear_panel, textvariable=dock_pos_var, values=["bottom", "left", "right"], state="readonly", width=18
    )
    dock_box.grid(row=2, column=1, sticky="w")

    tk.Checkbutton(
        appear_panel,
        text="Natural Scrolling (macOS Trackpad Style)",
        variable=natural_scroll_var,
        bg=SURFACE,
        fg=TEXT,
        selectcolor=BG,
        activebackground=SURFACE,
        activeforeground=CYAN,
        font=("Segoe UI", 10),
    ).grid(row=3, column=0, columnspan=2, sticky="w", pady=(10, 4))

    def save_style() -> None:
        updated = AppearanceConfig(
            mode=mode_var.get(),
            accent_name=accent_var.get(),
            dock_position=dock_pos_var.get(),
            natural_scrolling=natural_scroll_var.get(),
        )
        saved_to = save_appearance(updated)
        messagebox.showinfo(
            "Zient Appearance",
            f"Saved!\nMode: {updated.mode.upper()} (Active: {updated.resolved_mode().upper()})\n"
            f"Accent: {updated.accent_name} ({updated.accent_hex})\n"
            f"Wallpaper: {updated.wallpaper_path}\nFile: {saved_to}",
        )

    tk.Button(
        appear_tab,
        text="Save Appearance Settings",
        command=save_style,
        bg=ACCENT,
        fg="#FFFFFF",
        relief="flat",
        padx=16,
        pady=8,
        font=("Segoe UI", 10, "bold"),
    ).pack(anchor="e", pady=(14, 0))

    # --- Tab 4: System Info ---
    sys_tab = tk.Frame(notebook, bg=BG, padx=20, pady=20)
    notebook.add(sys_tab, text="System Info")
    summary = collect_system_summary()
    rows = [
        ("Operating System", summary.os_name),
        ("Kernel", summary.kernel),
        ("Architecture", summary.architecture),
        ("CPU Cores", str(summary.cpu_cores)),
        ("Free Disk Space", f"{summary.disk_free_gb} GB"),
        ("Dual Boot Status", summary.dual_boot_status),
        ("Flatpak Store Ready", "Yes" if summary.flatpak_available else "Pending (Linux)"),
        ("Wine / Zient Bridge", "Yes" if summary.wine_available else "Pending (Linux)"),
        ("Timeshift Snapshots", "Yes" if summary.timeshift_available else "Pending (Linux)"),
    ]
    panel = tk.Frame(sys_tab, bg=SURFACE, padx=20, pady=16)
    panel.pack(fill="x")
    for i, (label, value) in enumerate(rows):
        tk.Label(panel, text=label, bg=SURFACE, fg=MUTED, font=("Segoe UI", 10, "bold")).grid(
            row=i, column=0, sticky="w", pady=5, padx=(0, 24)
        )
        tk.Label(panel, text=value, bg=SURFACE, fg=TEXT, font=("Segoe UI", 10)).grid(
            row=i, column=1, sticky="w", pady=5
        )

    root.mainloop()


if __name__ == "__main__":
    launch_center()
