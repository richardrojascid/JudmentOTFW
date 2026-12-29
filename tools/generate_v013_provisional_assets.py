#!/usr/bin/env python3
"""Genera sprites y retratos provisionales originales de V0.1.3.

Marcadores técnicos, no arte final. No copian assets de otros juegos.
No sustituyen el sprite jugable de ALIA ni rediseñan su identidad.
"""
from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "provisional" / "v013"


def write_png(path: Path, width: int, height: int, pixels: list[tuple[int, int, int, int]]) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            raw.extend(pixels[y * width + x])
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def fill(w: int, h: int) -> list[tuple[int, int, int, int]]:
    return [(0, 0, 0, 0)] * (w * h)


def set_px(pixels, w, x, y, color) -> None:
    if 0 <= x < w and 0 <= y:
        idx = y * w + x
        if 0 <= idx < len(pixels):
            pixels[idx] = color


def rect(pixels, w, x0, y0, x1, y1, color) -> None:
    for y in range(y0, y1):
        for x in range(x0, x1):
            set_px(pixels, w, x, y, color)


def soldier() -> tuple[int, int, list]:
    w, h = 16, 28
    p = fill(w, h)
    body = (62, 48, 44, 255)
    dark = (28, 22, 24, 255)
    rust = (138, 62, 42, 255)
    bone = (176, 164, 140, 255)
    steel = (120, 124, 132, 255)
    rect(p, w, 5, 2, 11, 8, bone)
    rect(p, w, 6, 4, 7, 6, dark)
    rect(p, w, 9, 4, 10, 6, dark)
    rect(p, w, 4, 8, 12, 20, body)
    rect(p, w, 3, 9, 5, 16, rust)
    rect(p, w, 5, 20, 8, 27, dark)
    rect(p, w, 8, 20, 11, 27, dark)
    rect(p, w, 12, 10, 14, 22, steel)
    rect(p, w, 11, 8, 15, 10, rust)
    return w, h, p


def winged() -> tuple[int, int, list]:
    w, h = 22, 18
    p = fill(w, h)
    wing = (72, 46, 78, 255)
    membrane = (118, 64, 92, 255)
    body = (48, 28, 36, 255)
    eye = (220, 92, 48, 255)
    rect(p, w, 0, 6, 8, 10, wing)
    rect(p, w, 14, 6, 22, 10, wing)
    rect(p, w, 1, 4, 7, 7, membrane)
    rect(p, w, 15, 4, 21, 7, membrane)
    rect(p, w, 8, 5, 14, 14, body)
    rect(p, w, 9, 7, 11, 9, eye)
    rect(p, w, 12, 7, 14, 9, eye)
    rect(p, w, 10, 13, 12, 17, body)
    return w, h, p


def guardian() -> tuple[int, int, list]:
    w, h = 22, 34
    p = fill(w, h)
    stone = (78, 74, 70, 255)
    moss = (52, 68, 48, 255)
    crack = (36, 32, 30, 255)
    rune = (168, 92, 48, 255)
    rect(p, w, 4, 2, 18, 12, stone)
    rect(p, w, 7, 6, 10, 9, crack)
    rect(p, w, 12, 6, 15, 9, crack)
    rect(p, w, 2, 12, 20, 26, stone)
    rect(p, w, 3, 14, 7, 24, moss)
    rect(p, w, 9, 16, 13, 20, rune)
    rect(p, w, 5, 26, 10, 33, crack)
    rect(p, w, 12, 26, 17, 33, crack)
    rect(p, w, 18, 10, 21, 28, stone)
    return w, h, p


def soul() -> tuple[int, int, list]:
    w, h = 16, 20
    p = fill(w, h)
    core = (168, 214, 232, 230)
    glow = (92, 146, 196, 180)
    veil = (48, 62, 92, 200)
    rect(p, w, 4, 2, 12, 12, glow)
    rect(p, w, 6, 4, 10, 10, core)
    rect(p, w, 5, 11, 11, 18, veil)
    rect(p, w, 3, 14, 6, 19, veil)
    rect(p, w, 10, 14, 13, 19, veil)
    set_px(p, w, 7, 6, (240, 248, 255, 255))
    return w, h, p


def herald() -> tuple[int, int, list]:
    w, h = 24, 40
    p = fill(w, h)
    cloak = (42, 18, 28, 255)
    trim = (168, 72, 48, 255)
    bone = (188, 176, 154, 255)
    abyss = (18, 10, 16, 255)
    gold = (196, 154, 72, 255)
    rect(p, w, 8, 2, 16, 10, bone)
    rect(p, w, 10, 5, 12, 7, abyss)
    rect(p, w, 13, 5, 15, 7, abyss)
    rect(p, w, 6, 10, 18, 28, cloak)
    rect(p, w, 5, 11, 7, 26, trim)
    rect(p, w, 17, 11, 19, 26, trim)
    rect(p, w, 9, 14, 15, 18, gold)
    rect(p, w, 7, 28, 11, 39, abyss)
    rect(p, w, 13, 28, 17, 39, abyss)
    rect(p, w, 2, 12, 6, 22, cloak)
    rect(p, w, 18, 8, 22, 24, trim)
    return w, h, p


def projectile() -> tuple[int, int, list]:
    w, h = 8, 8
    p = fill(w, h)
    rect(p, w, 2, 2, 6, 6, (120, 180, 230, 255))
    rect(p, w, 3, 3, 5, 5, (220, 240, 255, 255))
    return w, h, p


def portrait(kind: str) -> tuple[int, int, list]:
    makers = {
        "soldier": soldier,
        "winged": winged,
        "guardian": guardian,
        "soul": soul,
        "herald": herald,
    }
    w, h, src = makers[kind]()
    pw, ph = 32, 32
    p = fill(pw, ph)
    rect(p, pw, 0, 0, 32, 32, (22, 16, 20, 255))
    ox = (pw - w) // 2
    oy = (ph - h) // 2
    for y in range(h):
        for x in range(w):
            c = src[y * w + x]
            if c[3] > 0:
                set_px(p, pw, ox + x, oy + y, c)
    return pw, ph, p


def main() -> None:
    sprites = {
        "enemy_soldier_provisional.png": soldier,
        "enemy_winged_provisional.png": winged,
        "enemy_guardian_provisional.png": guardian,
        "enemy_soul_provisional.png": soul,
        "enemy_herald_provisional.png": herald,
        "magic_bolt_provisional.png": projectile,
    }
    for name, maker in sprites.items():
        w, h, pixels = maker()
        write_png(OUT / "sprites" / name, w, h, pixels)
    for kind in ["soldier", "winged", "guardian", "soul", "herald"]:
        w, h, pixels = portrait(kind)
        write_png(OUT / "portraits" / f"{kind}_portrait_provisional.png", w, h, pixels)
    print(f"wrote provisional v013 assets under {OUT}")


if __name__ == "__main__":
    main()
