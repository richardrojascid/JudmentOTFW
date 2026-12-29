#!/usr/bin/env python3
"""Genera recursos visuales provisionales originales de V0.1.2.

Estos PNG son marcadores técnicos, no arte final. No copian assets de otros juegos.
Sustituibles sin cambiar la lógica de gameplay.
"""
from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "provisional" / "v012"
FRAME_W = 16
FRAME_H = 32
FRAMES = [
    "idle", "idle_alt", "walk", "run", "jump", "double_jump", "fall", "land",
    "dash", "glide", "light_1", "light_2", "light_3", "heavy", "air", "down",
    "block", "parry", "counter", "hurt", "death", "execute", "transform", "wings",
]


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


POSE = {
    "idle": (0, 0, 0, 0),
    "idle_alt": (0, 1, 0, 1),
    "walk": (1, 0, 1, 0),
    "run": (2, 1, 2, 0),
    "jump": (0, -2, -1, -2),
    "double_jump": (0, -3, 1, -3),
    "fall": (0, 1, 1, 2),
    "land": (0, 2, 0, 1),
    "dash": (3, 0, 2, 0),
    "glide": (0, 0, -2, 1),
    "light_1": (1, 0, 3, 0),
    "light_2": (2, 0, 4, -1),
    "light_3": (1, 1, 5, 0),
    "heavy": (2, 1, 6, -2),
    "air": (1, -1, 4, 1),
    "down": (0, 2, 1, 4),
    "block": (-1, 0, -2, 0),
    "parry": (0, 0, 2, -2),
    "counter": (2, 0, 5, 0),
    "hurt": (-2, 1, -1, 1),
    "death": (0, 8, 0, 6),
    "execute": (1, 0, 6, -3),
    "transform": (0, -1, 0, -1),
    "wings": (0, 0, 0, 0),
}


def draw_alia_frame(name: str) -> list[tuple[int, int, int, int]]:
    pixels = fill(FRAME_W, FRAME_H, (0, 0, 0, 0))
    body = (214, 196, 168, 255)
    cloak = (72, 58, 92, 255)
    hair = (48, 36, 42, 255)
    wing = (232, 220, 188, 230)
    accent = (236, 196, 92, 255)
    outline = (28, 18, 24, 255)
    dx, dy, arm, leg = POSE[name]
    cx = 8 + dx
    head_y = 6 + dy
    # halo / wings marker
    if name in ("glide", "double_jump", "wings", "transform"):
        rect(pixels, FRAME_W, 1, 10 + dy, 5, 20 + dy, wing)
        rect(pixels, FRAME_W, 11, 10 + dy, 15, 20 + dy, wing)
    if name == "wings":
        return pixels
    # hair
    rect(pixels, FRAME_W, cx - 3, head_y - 2, cx + 3, head_y + 3, hair)
    # head
    rect(pixels, FRAME_W, cx - 2, head_y, cx + 2, head_y + 5, body)
    set_px(pixels, FRAME_W, cx - 1, head_y + 2, outline)
    set_px(pixels, FRAME_W, cx + 1, head_y + 2, outline)
    # torso / clothing
    rect(pixels, FRAME_W, cx - 3, head_y + 5, cx + 3, head_y + 16, cloak)
    rect(pixels, FRAME_W, cx - 2, head_y + 6, cx + 2, head_y + 12, body)
    set_px(pixels, FRAME_W, cx, head_y + 8, accent)
    # arms
    arm_y = head_y + 8
    rect(pixels, FRAME_W, cx + 2, arm_y, cx + 3 + max(arm, 0), arm_y + 2, body)
    rect(pixels, FRAME_W, cx - 3 + min(arm, 0), arm_y, cx - 2, arm_y + 2, body)
    if name.startswith("light") or name in ("heavy", "air", "down", "counter", "execute", "parry"):
        rect(pixels, FRAME_W, cx + 3, arm_y - 1, cx + 3 + max(arm, 2), arm_y + 1, accent)
    # legs
    base_leg = 26 + dy
    rect(pixels, FRAME_W, cx - 2, head_y + 16, cx - 1, min(base_leg + max(leg, 0), 31), cloak)
    rect(pixels, FRAME_W, cx + 1, head_y + 16, cx + 2, min(base_leg + max(-leg, 0), 31), cloak)
    if name == "death":
        rect(pixels, FRAME_W, 2, 24, 14, 28, cloak)
    if name == "land":
        rect(pixels, FRAME_W, 3, 28, 13, 31, cloak)
    return pixels


def sheet() -> None:
    width = FRAME_W * len(FRAMES)
    pixels = fill(width, FRAME_H, (0, 0, 0, 0))
    for i, name in enumerate(FRAMES):
        frame = draw_alia_frame(name)
        for y in range(FRAME_H):
            for x in range(FRAME_W):
                pixels[y * width + i * FRAME_W + x] = frame[y * FRAME_W + x]
    write_png(OUT / "sprites" / "alia_sheet_provisional.png", width, FRAME_H, pixels)
    write_png(OUT / "sprites" / "alia_idle_provisional.png", FRAME_W, FRAME_H, draw_alia_frame("idle"))


def dummy() -> None:
    w, h = 16, 28
    pixels = fill(w, h, (0, 0, 0, 0))
    rect(pixels, w, 5, 2, 11, 9, (168, 148, 120, 255))
    rect(pixels, w, 4, 9, 12, 22, (96, 78, 64, 255))
    rect(pixels, w, 3, 22, 7, 27, (70, 56, 48, 255))
    rect(pixels, w, 9, 22, 13, 27, (70, 56, 48, 255))
    write_png(OUT / "sprites" / "training_dummy_provisional.png", w, h, pixels)


def particles() -> None:
    spark = fill(6, 6, (0, 0, 0, 0))
    rect(spark, 6, 2, 0, 4, 6, (255, 220, 120, 255))
    rect(spark, 6, 0, 2, 6, 4, (255, 220, 120, 255))
    write_png(OUT / "particles" / "spark_provisional.png", 6, 6, spark)
    mote = fill(5, 5, (0, 0, 0, 0))
    rect(mote, 5, 1, 1, 4, 4, (180, 220, 255, 230))
    write_png(OUT / "particles" / "celestial_mote_provisional.png", 5, 5, mote)
    dark = fill(6, 6, (0, 0, 0, 0))
    rect(dark, 6, 1, 1, 5, 5, (90, 24, 48, 240))
    write_png(OUT / "particles" / "dark_impact_provisional.png", 6, 6, dark)
    flash = fill(8, 8, (0, 0, 0, 0))
    rect(flash, 8, 3, 0, 5, 8, (255, 248, 210, 255))
    rect(flash, 8, 0, 3, 8, 5, (255, 248, 210, 255))
    write_png(OUT / "particles" / "parry_flash_provisional.png", 8, 8, flash)


def tints() -> None:
    exp = fill(FRAME_W, FRAME_H, (0, 0, 0, 0))
    rect(exp, FRAME_W, 3, 4, 13, 28, (255, 230, 160, 90))
    write_png(OUT / "sprites" / "alia_expiacion_tint_provisional.png", FRAME_W, FRAME_H, exp)
    con = fill(FRAME_W, FRAME_H, (0, 0, 0, 0))
    rect(con, FRAME_W, 3, 4, 13, 28, (180, 40, 60, 100))
    write_png(OUT / "sprites" / "alia_condena_tint_provisional.png", FRAME_W, FRAME_H, con)


def readme() -> None:
    (OUT / "README.md").write_text(
        "# Recursos provisionales V0.1.2\n\n"
        "Marcadores técnicos originales de ALIA, maniquí, partículas y tintes.\n"
        "No son arte final. No copian assets de otros juegos.\n"
        "Sustituir estos archivos no debe exigir cambiar la lógica: las rutas viven en presentación.\n"
        "Especificación de frames: `docs/alia_animation_spec.md`.\n",
        encoding="utf-8",
    )


def main() -> None:
    sheet()
    dummy()
    particles()
    tints()
    readme()
    print("Generados recursos provisionales V0.1.2 en", OUT)


if __name__ == "__main__":
    main()
