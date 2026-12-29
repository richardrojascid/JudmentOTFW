#!/usr/bin/env python3
"""Genera recursos visuales provisionales originales de V0.1.1.

Estos PNG son marcadores técnicos, no arte final. No copian assets de otros juegos.
Sustituibles sin cambiar la lógica de gameplay.
"""
from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "provisional" / "v011"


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
            if color[3] < 255 and pixels[idx][3] > 0:
                src_a = color[3] / 255.0
                dst = pixels[idx]
                inv = 1.0 - src_a
                pixels[idx] = (
                    int(color[0] * src_a + dst[0] * inv),
                    int(color[1] * src_a + dst[1] * inv),
                    int(color[2] * src_a + dst[2] * inv),
                    min(255, color[3] + dst[3]),
                )
            else:
                pixels[idx] = color


def rect(pixels: list, w: int, x0: int, y0: int, x1: int, y1: int, color: tuple[int, int, int, int]) -> None:
    for y in range(y0, y1):
        for x in range(x0, x1):
            set_px(pixels, w, x, y, color)


def dither(x: int, y: int) -> int:
    return ((x * 13 + y * 7) ^ (x * y)) & 7


def make_sky() -> None:
    w, h = 1280, 360
    px = fill(w, h, (0, 0, 0, 0))
    for y in range(h):
        t = y / max(h - 1, 1)
        for x in range(w):
            band = math.sin((x + y * 0.4) * 0.018) * 8
            r = int(18 + 28 * t + band * 0.3)
            g = int(10 + 14 * t)
            b = int(28 + 22 * t + band * 0.4)
            if y < 90 and dither(x, y) < 2:
                r += 6
                b += 8
            set_px(px, w, x, y, (max(0, r), max(0, g), max(0, b), 255))
    # Eclipse original: disco ceniciento, no un sol copiado.
    for y in range(28, 118):
        for x in range(860, 980):
            dx = x - 918
            dy = y - 72
            d2 = dx * dx + dy * dy
            if d2 < 36 * 36:
                set_px(px, w, x, y, (86, 42, 38, 255))
            if d2 < 22 * 22:
                set_px(px, w, x, y, (22, 12, 18, 255))
            if 28 * 28 < d2 < 34 * 34 and dy < 4:
                set_px(px, w, x, y, (168, 86, 54, 255))
    # Nubes de tormenta en bandas horizontales.
    for i, (cy, ch, alpha) in enumerate(((48, 18, 90), (78, 14, 70), (110, 22, 80))):
        for y in range(cy, min(h, cy + ch)):
            for x in range(w):
                wave = int(6 * math.sin(x * 0.03 + i))
                if abs(y - (cy + ch // 2 + wave)) < ch // 2:
                    set_px(px, w, x, y, (36, 28, 44, alpha))
    write_png(OUT / "backgrounds" / "sky_horizon_provisional.png", w, h, px)


def _gothic_spire(px, w, h, x: int, base_y: int, height: int, width: int, color: tuple[int, int, int, int]) -> None:
    rect(px, w, x, base_y - height, x + width, base_y, color)
    # Aguja
    mid = x + width // 2
    for i in range(18):
        half = max(1, width // 2 - i // 2)
        rect(px, w, mid - half, base_y - height - i, mid + half, base_y - height - i + 1, color)
    # Ventanal
    rect(px, w, mid - 2, base_y - height + 16, mid + 2, base_y - height + 34, (92, 48, 36, 180))


def make_distant() -> None:
    w, h = 1280, 360
    px = fill(w, h, (0, 0, 0, 0))
    color = (28, 18, 36, 255)
    darker = (18, 12, 24, 255)
    bases = [
        (40, 250, 70, 210), (130, 248, 42, 160), (210, 252, 88, 240),
        (340, 246, 54, 180), (430, 250, 96, 260), (560, 244, 38, 150),
        (640, 250, 78, 230), (760, 248, 50, 190), (850, 252, 110, 270),
        (1000, 246, 46, 170), (1080, 250, 82, 220), (1200, 248, 60, 200),
    ]
    for x, base, width, height in bases:
        _gothic_spire(px, w, h, x, base, height, width, color if x % 2 == 0 else darker)
    # Muralla distante
    rect(px, w, 0, 248, w, 278, (22, 16, 30, 230))
    for x in range(0, w, 28):
        rect(px, w, x, 236, x + 10, 248, (22, 16, 30, 230))
    write_png(OUT / "backgrounds" / "distant_architecture_provisional.png", w, h, px)


def make_mid() -> None:
    w, h = 1280, 360
    px = fill(w, h, (0, 0, 0, 0))
    stone = (46, 30, 42, 255)
    # Columnas rotas
    for x, top in ((80, 150), (180, 120), (310, 168), (470, 132), (620, 158), (790, 118), (940, 146), (1100, 136)):
        rect(px, w, x, top, x + 18, 300, stone)
        rect(px, w, x - 4, top, x + 22, top + 8, (62, 40, 50, 255))
        if x % 40 == 0:
            rect(px, w, x + 6, top + 20, x + 12, top + 48, (78, 42, 36, 200))
    # Arcos góticos
    for x0 in (240, 520, 860):
        rect(px, w, x0, 170, x0 + 12, 292, stone)
        rect(px, w, x0 + 70, 170, x0 + 82, 292, stone)
        for i in range(36):
            y = 170 - int(18 * math.sin(i / 35 * math.pi))
            rect(px, w, x0 + i * 2, y, x0 + i * 2 + 3, y + 8, stone)
    # Vegetación oscura
    for x in range(20, w, 46):
        for y in range(250, 310):
            if (x + y) % 5 == 0:
                set_px(px, w, x + (y % 7), y, (18, 36, 24, 220))
                set_px(px, w, x + (y % 5) + 2, y - 4, (12, 28, 18, 200))
    write_png(OUT / "backgrounds" / "mid_architecture_provisional.png", w, h, px)


def make_sea() -> None:
    w, h = 1280, 96
    px = fill(w, h, (0, 0, 0, 0))
    for y in range(h):
        t = y / max(h - 1, 1)
        for x in range(w):
            wave = math.sin(x * 0.09 + y * 0.2) * 10
            r = int(12 + 8 * t)
            g = int(22 + 18 * t + wave * 0.2)
            b = int(36 + 24 * t + wave * 0.4)
            alpha = 210 if y > 8 else 80
            set_px(px, w, x, y, (r, max(0, g), max(0, b), alpha))
        # Crestas
        if y % 11 == 0:
            for x in range(0, w, 3):
                if int(math.sin(x * 0.2 + y) * 4) > 1:
                    set_px(px, w, x, y, (90, 120, 132, 160))
    write_png(OUT / "backgrounds" / "sea_provisional.png", w, h, px)


def make_foreground() -> None:
    w, h = 1280, 360
    px = fill(w, h, (0, 0, 0, 0))
    # Solo bordes inferiores y laterales: no tapa plataformas ni enemigos.
    for x in range(w):
        height = 18 + int(8 * math.sin(x * 0.05)) + (x % 9)
        for y in range(h - height, h):
            set_px(px, w, x, y, (8, 6, 10, 210))
    for x0, top in ((0, 280), (1180, 270)):
        rect(px, w, x0, top, x0 + 90, h, (10, 8, 12, 200))
        for i in range(20):
            set_px(px, w, x0 + 20 + i, top - i // 2, (16, 28, 18, 180))
    write_png(OUT / "backgrounds" / "foreground_provisional.png", w, h, px)


def make_fog() -> None:
    w, h = 256, 64
    px = fill(w, h, (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            n = math.sin(x * 0.07) * math.cos(y * 0.11) + math.sin((x + y) * 0.04)
            a = int(max(0, min(90, 28 + n * 30)))
            set_px(px, w, x, y, (78, 86, 102, a))
    write_png(OUT / "backgrounds" / "fog_provisional.png", w, h, px)


def make_wreck() -> None:
    w, h = 96, 48
    px = fill(w, h, (0, 0, 0, 0))
    # Casco volcado
    for y in range(18, 42):
        span = 10 + (y - 18)
        rect(px, w, 8, y, min(w - 4, 8 + span * 2), y + 1, (52, 34, 28, 255))
    rect(px, w, 22, 8, 28, 28, (38, 26, 22, 255))
    rect(px, w, 26, 4, 30, 18, (70, 58, 40, 255))
    # Mástil caído
    for i in range(40):
        set_px(px, w, 30 + i, 16 + i // 4, (44, 32, 26, 255))
    write_png(OUT / "props" / "shipwreck_provisional.png", w, h, px)


def make_column() -> None:
    w, h = 28, 80
    px = fill(w, h, (0, 0, 0, 0))
    rect(px, w, 6, 10, 22, 78, (58, 42, 50, 255))
    rect(px, w, 4, 6, 24, 14, (74, 52, 58, 255))
    rect(px, w, 2, 72, 26, 80, (48, 34, 40, 255))
    # Grieta
    for i in range(24):
        set_px(px, w, 12 + (i % 3), 20 + i, (28, 18, 22, 255))
    # Capitel roto
    rect(px, w, 8, 0, 18, 8, (64, 46, 52, 255))
    write_png(OUT / "props" / "broken_column_provisional.png", w, h, px)


def make_vegetation() -> None:
    w, h = 32, 40
    px = fill(w, h, (0, 0, 0, 0))
    rect(px, w, 14, 16, 18, 40, (28, 22, 18, 255))
    for y in range(4, 28):
        span = 4 + (y // 3)
        for x in range(16 - span, 16 + span):
            if (x + y) % 2 == 0:
                set_px(px, w, x, y, (16, 32, 20, 230))
    write_png(OUT / "props" / "dark_vegetation_provisional.png", w, h, px)


def make_fortress() -> None:
    w, h = 160, 180
    px = fill(w, h, (0, 0, 0, 0))
    stone = (42, 30, 38, 255)
    rect(px, w, 10, 40, 150, 180, stone)
    # Torres
    rect(px, w, 0, 20, 36, 180, (36, 24, 32, 255))
    rect(px, w, 124, 20, 160, 180, (36, 24, 32, 255))
    for x in (4, 128):
        for i in range(16):
            rect(px, w, x + i // 2, 20 - i, x + 32 - i // 2, 21 - i, (36, 24, 32, 255))
    # Portón
    rect(px, w, 58, 92, 102, 180, (18, 10, 14, 255))
    for i in range(22):
        y = 92 - int(16 * math.sin(i / 21 * math.pi))
        rect(px, w, 58 + i * 2, y, 60 + i * 2, y + 6, stone)
    # Ventanas
    rect(px, w, 28, 56, 36, 78, (96, 48, 32, 200))
    rect(px, w, 124, 56, 132, 78, (96, 48, 32, 200))
    write_png(OUT / "props" / "fortress_gate_provisional.png", w, h, px)


def make_soul() -> None:
    w, h = 10, 16
    px = fill(w, h, (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            dx = x - 4.5
            dy = y - 8
            if dx * dx / 10 + dy * dy / 28 < 1:
                set_px(px, w, x, y, (150, 210, 230, 200))
    set_px(px, w, 4, 5, (230, 250, 255, 255))
    write_png(OUT / "sprites" / "soul_wisp_provisional.png", w, h, px)


def _alia_frame(kind: str) -> list[tuple[int, int, int, int]]:
    w, h = 16, 32
    px = fill(w, h, (0, 0, 0, 0))
    # Halo
    rect(px, w, 4, 1, 12, 3, (232, 196, 92, 255))
    # Cabeza
    rect(px, w, 5, 3, 11, 9, (236, 210, 188, 255))
    set_px(px, w, 6, 6, (40, 24, 28, 255))
    set_px(px, w, 9, 6, (40, 24, 28, 255))
    cloak = (168, 52, 72, 255)
    wing = (214, 214, 226, 255)
    if kind == "hurt":
        cloak = (140, 40, 48, 255)
    if kind == "dead":
        cloak = (60, 24, 32, 255)
    body_top = 9
    if kind in ("jump", "fall"):
        body_top = 8
    rect(px, w, 4, body_top, 12, 24, cloak)
    # Alas rotas
    if kind == "dash":
        rect(px, w, 0, 12, 4, 18, wing)
        rect(px, w, 12, 10, 16, 16, wing)
    elif kind in ("jump", "fall"):
        rect(px, w, 1, 8, 4, 16, wing)
        rect(px, w, 12, 9, 15, 17, wing)
    else:
        rect(px, w, 1, 10, 4, 16, wing)
        rect(px, w, 12, 11, 15, 15, wing)
    # Piernas según estado
    if kind == "walk":
        rect(px, w, 4, 24, 7, 31, (36, 24, 28, 255))
        rect(px, w, 9, 24, 12, 30, (36, 24, 28, 255))
    elif kind == "run":
        rect(px, w, 3, 24, 6, 31, (36, 24, 28, 255))
        rect(px, w, 10, 23, 13, 30, (36, 24, 28, 255))
    elif kind == "land":
        rect(px, w, 4, 25, 8, 31, (36, 24, 28, 255))
        rect(px, w, 8, 25, 12, 31, (36, 24, 28, 255))
    elif kind == "dead":
        rect(px, w, 2, 26, 14, 30, (36, 24, 28, 255))
    else:
        rect(px, w, 5, 24, 8, 31, (36, 24, 28, 255))
        rect(px, w, 8, 24, 11, 31, (36, 24, 28, 255))
    if kind in ("attack", "counter"):
        rect(px, w, 12, 12, 16, 16, (200, 190, 160, 255))
        rect(px, w, 13, 8, 15, 20, (180, 170, 140, 255))
    if kind == "block":
        rect(px, w, 11, 10, 15, 20, (160, 150, 120, 255))
    return px


def make_alia_sheet() -> None:
    kinds = ["idle", "walk", "run", "jump", "fall", "land", "dash", "attack", "block", "hurt", "dead", "wings"]
    fw, fh = 16, 32
    w, h = fw * len(kinds), fh
    sheet = fill(w, h, (0, 0, 0, 0))
    for i, kind in enumerate(kinds):
        frame = _alia_frame(kind if kind != "wings" else "jump")
        for y in range(fh):
            for x in range(fw):
                sheet[y * w + i * fw + x] = frame[y * fw + x]
    write_png(OUT / "sprites" / "alia_sheet_provisional.png", w, h, sheet)
    # Marcador base sigue existiendo; se copia el idle como sprite de escena.
    idle = _alia_frame("idle")
    write_png(OUT / "sprites" / "alia_idle_provisional.png", fw, fh, idle)
    # Capas de apariencia
    for name, tint in (("expiacion", (220, 190, 110, 70)), ("condena", (160, 40, 56, 80))):
        layer = fill(fw, fh, (0, 0, 0, 0))
        for y in range(fh):
            for x in range(fw):
                if idle[y * fw + x][3] > 0:
                    layer[y * fw + x] = tint
        write_png(OUT / "sprites" / f"alia_{name}_tint_provisional.png", fw, fh, layer)


def make_particles() -> None:
    # Lluvia
    rain = fill(2, 8, (0, 0, 0, 0))
    rect(rain, 2, 0, 0, 2, 8, (160, 180, 200, 180))
    write_png(OUT / "particles" / "rain_drop_provisional.png", 2, 8, rain)
    # Nieve
    snow = fill(4, 4, (0, 0, 0, 0))
    set_px(snow, 4, 1, 1, (230, 236, 244, 220))
    set_px(snow, 4, 2, 1, (230, 236, 244, 200))
    set_px(snow, 4, 1, 2, (210, 220, 230, 180))
    write_png(OUT / "particles" / "snow_flake_provisional.png", 4, 4, snow)
    # Ceniza
    ash = fill(4, 4, (0, 0, 0, 0))
    set_px(ash, 4, 1, 1, (180, 150, 120, 200))
    set_px(ash, 4, 2, 2, (140, 110, 90, 160))
    write_png(OUT / "particles" / "ash_provisional.png", 4, 4, ash)
    # Chispa
    spark = fill(4, 4, (0, 0, 0, 0))
    set_px(spark, 4, 1, 1, (255, 220, 140, 255))
    set_px(spark, 4, 2, 2, (255, 160, 60, 220))
    write_png(OUT / "particles" / "spark_provisional.png", 4, 4, spark)
    # Pluma
    feather = fill(6, 8, (0, 0, 0, 0))
    for y in range(8):
        set_px(feather, 6, 2, y, (200, 200, 210, 220))
        if y % 2 == 0:
            set_px(feather, 6, 1, y, (170, 170, 184, 160))
            set_px(feather, 6, 3, y, (170, 170, 184, 160))
    write_png(OUT / "particles" / "feather_provisional.png", 6, 8, feather)
    # Magia
    magic = fill(6, 6, (0, 0, 0, 0))
    for y in range(6):
        for x in range(6):
            if (x - 2.5) ** 2 + (y - 2.5) ** 2 < 6:
                set_px(magic, 6, x, y, (180, 120, 220, 200))
    write_png(OUT / "particles" / "magic_provisional.png", 6, 6, magic)
    # Arena / playa
    sand = fill(48, 16, (0, 0, 0, 0))
    rect(sand, 48, 0, 0, 16, 16, (72, 58, 48, 255))
    rect(sand, 48, 0, 0, 16, 3, (98, 78, 62, 255))
    for x in range(0, 16, 3):
        set_px(sand, 48, x, 8, (54, 42, 36, 255))
    rect(sand, 48, 16, 0, 32, 16, (48, 52, 58, 255))
    rect(sand, 48, 16, 0, 32, 2, (86, 96, 104, 255))
    rect(sand, 48, 32, 0, 48, 16, (40, 32, 38, 255))
    rect(sand, 48, 32, 6, 48, 10, (90, 50, 44, 255))
    write_png(OUT / "tiles" / "costa_beach_tiles_provisional.png", 48, 16, sand)


def write_readme() -> None:
    text = (
        "# Recursos provisionales V0.1.1\n\n"
        "Marcadores técnicos originales de la Costa y del laboratorio gráfico.\n"
        "No son arte final. No copian assets de Blasphemous, The Last Night, "
        "The Last Faith, Dead Cells, Nine Sols ni de ningún otro título.\n"
        "Sustituir estos archivos no debe exigir cambiar la lógica de gameplay: "
        "las rutas viven en escenas de presentación.\n"
    )
    (OUT / "README.md").write_text(text, encoding="utf-8")


def main() -> None:
    make_sky()
    make_distant()
    make_mid()
    make_sea()
    make_foreground()
    make_fog()
    make_wreck()
    make_column()
    make_vegetation()
    make_fortress()
    make_soul()
    make_alia_sheet()
    make_particles()
    write_readme()
    print("V0.1.1 provisional assets written to", OUT)


if __name__ == "__main__":
    main()
