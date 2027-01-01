"""Windows VM readiness checker for Zient OS (for apps marked `needs_vm` like Adobe CC / Office)."""

from __future__ import annotations

import json
import platform
import shutil
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class VMReadiness:
    host_os: str
    kvm_device_present: bool
    qemu_installed: bool
    virt_manager_installed: bool
    recommended_ram_mb: int
    recommended_disk_gb: int
    ready: bool
    next_steps: tuple[str, ...]

    def to_dict(self) -> dict[str, object]:
        return {
            "host_os": self.host_os,
            "kvm_device_present": self.kvm_device_present,
            "qemu_installed": self.qemu_installed,
            "virt_manager_installed": self.virt_manager_installed,
            "recommended_ram_mb": self.recommended_ram_mb,
            "recommended_disk_gb": self.recommended_disk_gb,
            "ready": self.ready,
            "next_steps": list(self.next_steps),
        }


def check_vm_readiness() -> VMReadiness:
    kvm_present = Path("/dev/kvm").exists()
    qemu = shutil.which("qemu-system-x86_64") is not None
    virt_mgr = shutil.which("virt-manager") is not None
    steps: list[str] = []

    if not kvm_present:
        steps.append("Enable virtualization (Intel VT-x / AMD-V) in BIOS/UEFI when running Zient OS.")
    if not qemu:
        steps.append("Install QEMU/KVM via Zient Store (or apt package qemu-kvm).")
    if not virt_mgr:
        steps.append("Install virt-manager for zero-terminal VM setup.")
    if not steps:
        steps.append("System is ready to run a seamless Windows VM (WinApps / KVM) for Adobe CC & Office.")

    return VMReadiness(
        host_os=platform.system(),
        kvm_device_present=kvm_present,
        qemu_installed=qemu,
        virt_manager_installed=virt_mgr,
        recommended_ram_mb=8192,
        recommended_disk_gb=64,
        ready=kvm_present and qemu and virt_mgr,
        next_steps=tuple(steps),
    )


if __name__ == "__main__":
    print(json.dumps(check_vm_readiness().to_dict(), indent=2))
