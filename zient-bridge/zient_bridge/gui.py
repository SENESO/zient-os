"""Zero-terminal graphical wizard for Zient Bridge (double-click .exe / .msi)."""

from __future__ import annotations

import sys
import tkinter as tk
from pathlib import Path
from tkinter import filedialog, messagebox, ttk

from .compatibility import check_compatibility
from .prefix_manager import build_install_plan, execute_install_plan

STATUS_COLORS = {
    "native_recommended": "#06B6D4",
    "excellent": "#10B981",
    "good": "#2563EB",
    "needs_vm": "#F59E0B",
    "unsupported_anticheat": "#EF4444",
    "unknown": "#64748B",
}


def launch_gui(initial_file: str | None = None) -> None:
    # Prefer native GTK4/libadwaita UI on Linux (matches macOS/WhiteSur natively)
    try:
        from .gtk_gui import launch_gtk_bridge

        launch_gtk_bridge(initial_file)
        return
    except Exception:
        pass

    root = tk.Tk()
    root.title("Zient Bridge — Windows App Installer")
    root.geometry("580x360")
    root.configure(bg="#0F172A")

    style = ttk.Style()
    style.theme_use("clam")

    selected_path = tk.StringVar(value=initial_file or "")
    status_var = tk.StringVar(value="Select a Windows .exe or .msi file to check compatibility.")
    badge_var = tk.StringVar(value="READY")

    tk.Label(
        root,
        text="Zient Bridge",
        font=("Segoe UI", 20, "bold"),
        bg="#0F172A",
        fg="#F8FAFC",
    ).pack(anchor="w", padx=24, pady=(20, 2))
    tk.Label(
        root,
        text="Run Windows apps and games with one click — zero terminal required.",
        font=("Segoe UI", 10),
        bg="#0F172A",
        fg="#94A3B8",
    ).pack(anchor="w", padx=24, pady=(0, 16))

    file_frame = tk.Frame(root, bg="#0F172A")
    file_frame.pack(fill="x", padx=24)
    entry = tk.Entry(
        file_frame,
        textvariable=selected_path,
        bg="#1E293B",
        fg="#F8FAFC",
        insertbackground="#F8FAFC",
        relief="flat",
        font=("Segoe UI", 10),
    )
    entry.pack(side="left", fill="x", expand=True, ipady=6, padx=(0, 8))

    badge_label = tk.Label(
        root,
        textvariable=badge_var,
        bg="#2563EB",
        fg="#FFFFFF",
        font=("Segoe UI", 9, "bold"),
        padx=10,
        pady=4,
    )
    badge_label.pack(anchor="w", padx=24, pady=(18, 6))

    info_label = tk.Label(
        root,
        textvariable=status_var,
        bg="#1E293B",
        fg="#E2E8F0",
        wraplength=512,
        justify="left",
        anchor="nw",
        padx=12,
        pady=12,
        font=("Segoe UI", 10),
    )
    info_label.pack(fill="both", expand=True, padx=24, pady=(0, 16))

    def refresh_report() -> None:
        target = selected_path.get().strip()
        if not target:
            return
        report = check_compatibility(target)
        badge_var.set(report.status.upper().replace("_", " "))
        badge_label.configure(bg=STATUS_COLORS.get(report.status, "#64748B"))
        text = report.summary
        if report.native_alternative:
            text += f"\n\nNative Linux alternative: {report.native_alternative}"
        status_var.set(text)

    def browse() -> None:
        path = filedialog.askopenfilename(
            title="Choose Windows Installer",
            filetypes=[("Windows Installers", "*.exe *.msi"), ("All files", "*.*")],
        )
        if path:
            selected_path.set(path)
            refresh_report()

    def install() -> None:
        target = selected_path.get().strip()
        if not target:
            messagebox.showwarning("Zient Bridge", "Please select an .exe or .msi file first.")
            return
        report = check_compatibility(target)
        plan = build_install_plan(Path(target), report)
        ok, msg = execute_install_plan(plan, dry_run=False)
        if ok:
            messagebox.showinfo("Zient Bridge", msg)
        else:
            messagebox.showerror("Zient Bridge", msg)

    tk.Button(
        file_frame,
        text="Browse…",
        command=browse,
        bg="#334155",
        fg="#F8FAFC",
        relief="flat",
        padx=12,
        pady=5,
    ).pack(side="right")

    btn_frame = tk.Frame(root, bg="#0F172A")
    btn_frame.pack(fill="x", padx=24, pady=(0, 20))
    tk.Button(
        btn_frame,
        text="Check Compatibility",
        command=refresh_report,
        bg="#334155",
        fg="#F8FAFC",
        relief="flat",
        padx=14,
        pady=8,
    ).pack(side="left")
    tk.Button(
        btn_frame,
        text="Install with Zient Bridge",
        command=install,
        bg="#2563EB",
        fg="#FFFFFF",
        relief="flat",
        font=("Segoe UI", 10, "bold"),
        padx=16,
        pady=8,
    ).pack(side="right")

    if initial_file:
        refresh_report()

    root.mainloop()


if __name__ == "__main__":
    arg = sys.argv[1] if len(sys.argv) > 1 else None
    launch_gui(arg)
