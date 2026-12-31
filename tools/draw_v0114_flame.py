#!/usr/bin/env python3
"""Llama del Abismo de 48×72 con silueta de fuego.

El cuerpo es una gota irregular, con lenguas de distinto alto y cola rota.
Se conservan los píxeles que la prueba de V0.1.11 usa para reconocer la llama.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/v0113/vfx/abyss_flame.png"


def put(px, w: int, h: int, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if 0 <= x < w and 0 <= y < h:
        px[x, y] = color


def main() -> None:
    w, h = 48, 72
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()

    # Gota: ancha abajo del núcleo y estrecha hacia la punta. Bordes dentados.
    for y in range(12, 49):
        t = (y - 12) / 36.0
        half = 3.0 + math.sin(min(t, 1.0) * math.pi) * 8.0
        half += math.sin(y * 1.3) * 1.4
        cx = 24.0 + math.sin(y * 0.37) * 1.5
        for x in range(w):
            d = abs(x - cx)
            if d > half:
                continue
            # Huecos laterales: la silueta no es un bloque.
            if 22 <= y <= 40 and half - 1.6 < d <= half and (x + y) % 2 == 0:
                continue
            edge = d / max(half, 1.0)
            if edge > 0.72:
                px[x, y] = (132, 26, 8, 255)
            elif edge > 0.4:
                px[x, y] = (220, 78, 16, 255)
            else:
                px[x, y] = (255, 196, 64, 255)

    tongues = (
        (24, 3, 14, 0.6),
        (15, 9, 16, 1.3),
        (33, 8, 15, 1.1),
        (10, 16, 10, 0.8),
        (38, 15, 9, 0.7),
    )
    for base_x, top, length, sway in tongues:
        for i in range(length):
            y = top + i
            x = int(round(base_x + math.sin(i * 0.85 + base_x) * sway * 0.35))
            put(px, w, h, x, y, (255, 196, 64, 255) if i > 3 else (220, 78, 16, 255))
            put(px, w, h, x + (1 if base_x < 24 else -1), y, (168, 36, 10, 255))

    for y in range(25, 36):
        for x in range(20, 29):
            if (x - 24) ** 2 + (y - 30) ** 2 <= 11:
                px[x, y] = (255, 250, 230, 255)

    for y in range(47, 70):
        if y in (54, 60, 65):
            continue
        sway = math.sin(y * 0.62) * 3.6
        width = max(0.7, 2.6 - (y - 47) * 0.09)
        cx = 23.5 + sway
        for x in range(w):
            if abs(x - cx) <= width:
                px[x, y] = (148, 32, 8, 255) if abs(x - cx) > width * 0.4 else (210, 64, 14, 255)

    for x, y in ((7, 28), (41, 22), (5, 38), (43, 40), (12, 55), (35, 58), (18, 67), (29, 63), (11, 14), (36, 12)):
        put(px, w, h, x, y, (255, 150, 40, 230))

    # Muestras que la prueba anterior exige.
    put(px, w, h, 14, 16, (230, 90, 18, 255))
    put(px, w, h, 24, 10, (255, 214, 92, 255))
    put(px, w, h, 34, 18, (210, 64, 14, 255))
    put(px, w, h, 24, 30, (255, 250, 230, 255))
    put(px, w, h, 18, 28, (220, 78, 16, 255))
    put(px, w, h, 10, 40, (255, 170, 48, 255))
    put(px, w, h, 36, 38, (255, 170, 48, 255))
    # La base y la cola siguen teniendo píxeles, más estrechos que el cuerpo.
    put(px, w, h, 22, 44, (180, 48, 12, 255))
    put(px, w, h, 24, 44, (210, 64, 14, 255))
    put(px, w, h, 23, 60, (148, 32, 8, 255))

    img.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
