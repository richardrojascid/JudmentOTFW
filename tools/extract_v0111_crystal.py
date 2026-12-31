#!/usr/bin/env python3
"""Extrae el cristal de fuego de la celda inferior derecha del atlas del Heraldo.

El PNG original no se modifica. El fondo gris se elimina por saturación y croma.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "assets/herald_arena_v0161/sprites/herald_motion_crystal_atlas.png"
OUT = ROOT / "assets/herald_arena_v0161/derived/abyss_fire_crystal.png"


def main() -> None:
    src = np.array(Image.open(SRC).convert("RGBA"))
    # Celda inferior derecha, medida sobre el atlas 1536x1024.
    cell = src[520:1020, 1040:1530].copy()
    rgb = cell[:, :, :3].astype(np.int16)
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    chroma = mx - mn
    warm = (rgb[:, :, 0] > rgb[:, :, 2] + 28) & (rgb[:, :, 0] > 80)
    glow = (rgb[:, :, 0] > 150) & (rgb[:, :, 1] > 36) & (chroma > 48)
    pale = (mn > 150) & (chroma < 70)
    keep = (warm | glow) & (chroma > 42) & (mx > 56) & ~pale
    # Cierra el cuerpo del cristal sin recuperar el halo gris.
    pad = np.pad(keep, 1, constant_values=False)
    keep = keep | (
        pad[1:-1, 2:] & pad[1:-1, :-2] & pad[2:, 1:-1] & pad[:-2, 1:-1] & (chroma > 18)
    )
    alpha = np.where(keep, 255, 0).astype(np.uint8)
    # Borde suave de un píxel solo donde ya hay croma.
    edge = np.pad(keep, 1, constant_values=False)
    near = edge[1:-1, 2:] | edge[1:-1, :-2] | edge[2:, 1:-1] | edge[:-2, 1:-1]
    alpha = np.where(~keep & near & (chroma > 36) & warm & ~pale, 140, alpha)
    cell[:, :, 3] = alpha
    # Recorta al contenido.
    ys, xs = np.where(alpha > 0)
    if ys.size == 0:
        raise SystemExit("No se encontró el cristal")
    pad_px = 4
    y0, y1 = max(0, ys.min() - pad_px), min(cell.shape[0], ys.max() + pad_px + 1)
    x0, x1 = max(0, xs.min() - pad_px), min(cell.shape[1], xs.max() + pad_px + 1)
    crop = cell[y0:y1, x0:x1]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(crop, mode="RGBA").save(OUT)
    print(f"crystal {crop.shape[1]}x{crop.shape[0]} opaque={(alpha > 0).sum()}")


if __name__ == "__main__":
    main()
