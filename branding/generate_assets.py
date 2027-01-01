"""Zero-dependency PNG asset generator for Zient OS branding (Calamares & desktop)."""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path


def _write_png(path: Path, width: int, height: int, pixels: bytes) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw_rows = bytearray()
    stride = width * 4
    for y in range(height):
        raw_rows.append(0)  # filter type 0 (None)
        raw_rows.extend(pixels[y * stride : (y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    data = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw_rows), level=6))
        + chunk(b"IEND", b"")
    )
    path.write_bytes(data)


def _render_zient_mark(width: int, height: int, welcome: bool = False) -> bytes:
    buf = bytearray(width * height * 4)
    cx, cy = width / 2.0, height / 2.0
    radius = min(width, height) * (0.28 if welcome else 0.42)

    for y in range(height):
        ty = y / max(height - 1, 1)
        for x in range(width):
            tx = x / max(width - 1, 1)
            # Dark sleek slate gradient background for welcome, transparent for icons
            if welcome:
                r = int(15 + 15 * tx)
                g = int(23 + 22 * ty)
                b = int(42 + 44 * (0.5 * tx + 0.5 * ty))
                a = 255
            else:
                r = g = b = a = 0

            dx = x - cx
            dy = y - cy
            dist = math.hypot(dx, dy)

            # Soft glowing ring badge
            if dist <= radius:
                grad = max(0.0, min(1.0, (dx + radius) / (2.0 * radius)))
                r = int(37 * (1.0 - grad) + 6 * grad)
                g = int(99 * (1.0 - grad) + 182 * grad)
                b = int(235 * (1.0 - grad) + 212 * grad)
                a = 255

                # Crisp white geometric "Z" glyph inside circle
                nx = dx / radius
                ny = dy / radius
                in_top = -0.48 <= ny <= -0.28 and -0.48 <= nx <= 0.48
                in_bot = 0.28 <= ny <= 0.48 and -0.48 <= nx <= 0.48
                in_diag = -0.42 <= ny <= 0.42 and abs(nx + ny * 0.92) <= 0.14
                if in_top or in_bot or in_diag:
                    r, g, b, a = 248, 250, 252, 255
            elif welcome and dist <= radius * 1.35:
                glow = (1.0 - (dist - radius) / (radius * 0.35)) ** 2 * 0.35
                r = min(255, int(r + 6 * glow * 8))
                g = min(255, int(g + 182 * glow * 0.5))
                b = min(255, int(b + 212 * glow * 0.6))

            idx = (y * width + x) * 4
            buf[idx : idx + 4] = bytes((r, g, b, a))

    return bytes(buf)


def generate_all(out_dir: Path | None = None) -> list[Path]:
    target = out_dir or Path(__file__).resolve().parent
    target.mkdir(parents=True, exist_ok=True)
    outputs = [
        (target / "zient-icon.png", 128, 128, False),
        (target / "zient-logo.png", 256, 256, False),
        (target / "zient-welcome.png", 640, 320, True),
    ]
    created: list[Path] = []
    for path, w, h, welcome in outputs:
        _write_png(path, w, h, _render_zient_mark(w, h, welcome=welcome))
        created.append(path)
    return created


if __name__ == "__main__":
    for p in generate_all():
        print(f"Generated: {p}")
