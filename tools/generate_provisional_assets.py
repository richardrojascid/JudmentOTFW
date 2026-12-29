#!/usr/bin/env python3
"""Genera recursos visuales provisionales originales para JudmentOTFW.

Estos PNG son marcadores técnicos, no arte final. No usan assets de terceros.
"""
from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "provisional"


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


def fill(w: int, h: int, color: tuple[int, int, int, int]) -> list[tuple[int, int, int, int]]:
    return [color] * (w * h)


def set_px(pixels: list[tuple[int, int, int, int]], w: int, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if 0 <= x < w and 0 <= y:
        idx = y * w + x
        if 0 <= idx < len(pixels):
            pixels[idx] = color


def rect(pixels, w, x0, y0, x1, y1, color) -> None:
    for y in range(y0, y1):
        for x in range(x0, x1):
            set_px(pixels, w, x, y, color)


def make_tileset() -> None:
    # Atlas 48x16: floor, platform, accent. Original provisional tiles.
    w, h = 48, 16
    px = fill(w, h, (0, 0, 0, 0))
    # Tile 0: floor stone (V0.0.2 — más contraste costero)
    rect(px, w, 0, 0, 16, 16, (58, 44, 48, 255))
    rect(px, w, 0, 0, 16, 3, (98, 78, 72, 255))
    for x in range(0, 16, 4):
        rect(px, w, x, 7, x + 2, 15, (42, 32, 36, 255))
    set_px(px, w, 7, 12, (120, 92, 68, 255))
    # Tile 1: platform
    rect(px, w, 16, 0, 32, 16, (72, 52, 56, 255))
    rect(px, w, 16, 0, 32, 4, (156, 102, 74, 255))
    rect(px, w, 16, 11, 32, 16, (44, 30, 34, 255))
    # Tile 2: accent brick
    rect(px, w, 32, 0, 48, 16, (50, 38, 62, 255))
    rect(px, w, 32, 6, 48, 10, (132, 78, 68, 255))
    rect(px, w, 34, 2, 36, 14, (72, 48, 88, 255))
    write_png(OUT / "tiles" / "costa_tileset_provisional.png", w, h, px)


def make_alia() -> None:
    w, h = 16, 32
    px = fill(w, h, (0, 0, 0, 0))
    # Halo
    rect(px, w, 4, 1, 12, 3, (232, 196, 92, 255))
    rect(px, w, 5, 0, 11, 1, (232, 196, 92, 255))
    # Head
    rect(px, w, 5, 3, 11, 9, (214, 186, 168, 255))
    set_px(px, w, 6, 6, (40, 24, 28, 255))
    set_px(px, w, 9, 6, (40, 24, 28, 255))
    # Body / cloak
    rect(px, w, 4, 9, 12, 24, (92, 28, 48, 255))
    rect(px, w, 3, 12, 5, 22, (48, 18, 36, 255))
    rect(px, w, 11, 12, 13, 22, (48, 18, 36, 255))
    # Broken wing hints
    rect(px, w, 1, 10, 4, 16, (160, 160, 176, 255))
    rect(px, w, 12, 11, 15, 15, (120, 120, 136, 255))
    # Legs
    rect(px, w, 5, 24, 8, 31, (36, 24, 28, 255))
    rect(px, w, 8, 24, 11, 31, (36, 24, 28, 255))
    write_png(OUT / "sprites" / "alia_marker_provisional.png", w, h, px)


def make_background(name: str, painter) -> None:
    w, h = 1280, 360
    px = fill(w, h, (0, 0, 0, 0))
    painter(px, w, h)
    write_png(OUT / "backgrounds" / name, w, h, px)


def sky(px, w, h) -> None:
    for y in range(h):
        t = y / max(h - 1, 1)
        r = int(42 + 50 * t)
        g = int(22 + 24 * t)
        b = int(58 + 28 * t)
        for x in range(w):
            set_px(px, w, x, y, (r, g, b, 255))
    # Distant eclipse, placed in the opening camera view.
    for y in range(36, 120):
        for x in range(390, 490):
            dx = x - 440
            dy = y - 78
            if dx * dx + dy * dy < 32 * 32:
                set_px(px, w, x, y, (232, 112, 56, 255))
            if dx * dx + dy * dy < 20 * 20:
                set_px(px, w, x, y, (36, 16, 24, 255))


def ruins(px, w, h) -> None:
    # Silhouettes of coastal ruins
    bases = [(20, 210, 90, 360), (110, 180, 170, 360), (200, 230, 250, 360),
             (300, 160, 390, 360), (420, 200, 500, 360), (530, 220, 620, 360),
             (680, 190, 760, 360), (800, 170, 900, 360), (940, 220, 1040, 360),
             (1100, 185, 1220, 360)]
    for x0, y0, x1, y1 in bases:
        rect(px, w, x0, y0, x1, y1, (48, 32, 58, 255))
        rect(px, w, x0 + 8, y0 - 24, x0 + 22, y0, (48, 32, 58, 255))
        rect(px, w, x0 + 10, y0 + 16, x0 + 18, y0 + 28, (92, 58, 48, 255))
    # Broken arches
    rect(px, w, 250, 190, 290, 210, (48, 32, 58, 255))


def mist(px, w, h) -> None:
    for y in range(220, 340):
        alpha = 50 + (y - 220) // 2
        for x in range(w):
            wave = 8 if (x // 18 + y // 10) % 2 == 0 else 0
            set_px(px, w, x, y + wave // 8, (70, 78, 96, min(140, alpha)))


def foreground_rocks(px, w, h) -> None:
    rect(px, w, 0, 320, 80, 360, (12, 10, 14, 200))
    rect(px, w, 560, 310, 640, 360, (12, 10, 14, 200))
    rect(px, w, 40, 300, 70, 330, (18, 12, 16, 180))


def make_light_texture() -> None:
    w = h = 128
    px = fill(w, h, (0, 0, 0, 0))
    cx = cy = 63.5
    for y in range(h):
        for x in range(w):
            dx = x - cx
            dy = y - cy
            d = (dx * dx + dy * dy) ** 0.5 / 64.0
            a = max(0.0, 1.0 - d)
            a = a * a
            set_px(px, w, x, y, (255, 214, 160, int(255 * a)))
    write_png(OUT / "ui" / "light_cookie_provisional.png", w, h, px)


def make_enemy_sprite(name: str, body: tuple[int, int, int], accent: tuple[int, int, int]) -> None:
    w, h = 20, 28
    px = fill(w, h, (0, 0, 0, 0))
    rect(px, w, 4, 4, 16, 22, (*body, 255))
    rect(px, w, 6, 2, 14, 8, (*accent, 255))
    rect(px, w, 5, 20, 9, 27, (28, 22, 26, 255))
    rect(px, w, 11, 20, 15, 27, (28, 22, 26, 255))
    write_png(OUT / "sprites" / name, w, h, px)


def make_enemies() -> None:
    make_enemy_sprite("enemy_soldier_provisional.png", (72, 38, 42), (140, 90, 60))
    make_enemy_sprite("enemy_winged_provisional.png", (48, 52, 88), (180, 120, 200))
    make_enemy_sprite("enemy_guardian_provisional.png", (38, 28, 48), (180, 40, 48))


def make_soul_orb() -> None:
    w, h = 8, 8
    px = fill(w, h, (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            if (x - 3.5) ** 2 + (y - 3.5) ** 2 < 9:
                set_px(px, w, x, y, (120, 200, 240, 220))
    write_png(OUT / "sprites" / "soul_orb_provisional.png", w, h, px)


def make_relic() -> None:
    w, h = 12, 12
    px = fill(w, h, (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            dx = abs(x - 5.5)
            dy = abs(y - 5.5)
            if dx + dy < 5.5:
                set_px(px, w, x, y, (180, 140, 48, 255))
    rect(px, w, 4, 2, 8, 10, (92, 200, 220, 255))
    set_px(px, w, 5, 3, (240, 250, 255, 255))
    write_png(OUT / "sprites" / "relic_test_provisional.png", w, h, px)


def make_particle() -> None:
    w = h = 4
    px = fill(w, h, (0, 0, 0, 0))
    set_px(px, w, 1, 1, (220, 200, 170, 220))
    set_px(px, w, 2, 1, (220, 200, 170, 180))
    set_px(px, w, 1, 2, (220, 200, 170, 180))
    write_png(OUT / "ui" / "ash_particle_provisional.png", w, h, px)


def main() -> None:
    make_tileset()
    make_alia()
    make_background("sky_provisional.png", sky)
    make_background("ruins_provisional.png", ruins)
    make_background("mist_provisional.png", mist)
    make_background("foreground_provisional.png", foreground_rocks)
    make_relic()
    make_enemies()
    make_soul_orb()
    make_light_texture()
    make_particle()
    readme = OUT / "README.md"
    readme.write_text(
        "# Recursos provisionales\n\n"
        "Todos los archivos de esta carpeta son marcadores técnicos originales "
        "generados para validar resolución, parallax, iluminación y cámara.\n\n"
        "No son arte final. No copian assets de Blasphemous, The Last Night ni de ningún otro título.\n"
        "Deben sustituirse cuando exista arte aprobado.\n",
        encoding="utf-8",
    )
    print("Provisional assets written to", OUT)


if __name__ == "__main__":
    main()
