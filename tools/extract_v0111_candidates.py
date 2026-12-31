#!/usr/bin/env python3
"""Deriva máscaras de los atlas candidatos V0.1.6.3. Los PNG originales no se tocan."""

from __future__ import annotations

import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ALIA_SRC = ROOT / "assets/herald_arena_v0161/sprites/alia_turn_wings_atlas.png"
HERALD_SRC = ROOT / "assets/herald_arena_v0161/sprites/herald_motion_crystal_atlas.png"
OUT = ROOT / "assets/herald_arena_v0161/derived"
REVIEW = ROOT / "assets/herald_arena_v0161/derived/review"


def save_rgba(path: Path, arr: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(arr, mode="RGBA").save(path)


def review_pair(arr: np.ndarray, stem: str) -> None:
    REVIEW.mkdir(parents=True, exist_ok=True)
    rgb = arr[:, :, :3].astype(np.float32)
    a = (arr[:, :, 3:4].astype(np.float32) / 255.0)
    for name, bg in (("dark", (8, 8, 12)), ("light", (236, 232, 224))):
        base = np.zeros_like(rgb)
        base[:, :] = bg
        comp = (rgb * a + base * (1.0 - a)).astype(np.uint8)
        Image.fromarray(comp, mode="RGB").save(REVIEW / f"{stem}_{name}.png")


def components(mask: np.ndarray, min_area: int) -> list[tuple[int, int, int, int, int]]:
    h, w = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    found: list[tuple[int, int, int, int, int]] = []
    ys, xs = np.where(mask)
    for y0, x0 in zip(ys.tolist(), xs.tolist()):
        if seen[y0, x0]:
            continue
        stack = [(y0, x0)]
        seen[y0, x0] = True
        minx = maxx = x0
        miny = maxy = y0
        area = 0
        while stack:
            y, x = stack.pop()
            area += 1
            minx = min(minx, x)
            maxx = max(maxx, x)
            miny = min(miny, y)
            maxy = max(maxy, y)
            for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    stack.append((ny, nx))
        if area >= min_area:
            found.append((minx, miny, maxx, maxy, area))
    found.sort(key=lambda c: (c[1] // 80, c[0]))
    return found


def extract_alia() -> dict:
    src = np.array(Image.open(ALIA_SRC).convert("RGBA"))
    rgb = src[:, :, :3].astype(np.int16)
    alpha = src[:, :, 3]
    # Halo blanco/cian: píxeles claros, saturados en cian o casi blancos, pegados al borde.
    bright = (rgb[:, :, 0] > 190) & (rgb[:, :, 1] > 200) & (rgb[:, :, 2] > 200)
    cyan = (rgb[:, :, 2] > 170) & (rgb[:, :, 1] > 150) & (rgb[:, :, 0] < 190) & (rgb[:, :, 2] > rgb[:, :, 0] + 20)
    outline = (alpha > 20) & (bright | cyan)
    # Conserva el interior: un píxel de contorno solo se quita si tiene vecino transparente o de contorno.
    eroded = outline.copy()
    # Quita el anillo exterior del halo sin comer el cuerpo oscuro.
    body = (alpha > 40) & ~outline
    keep = body.copy()
    # Dilata el cuerpo 1 px para no perder el borde pintado oscuro.
    pad = np.pad(body, 1, constant_values=False)
    keep |= pad[1:-1, 2:] | pad[1:-1, :-2] | pad[2:, 1:-1] | pad[:-2, 1:-1]
    cleaned = src.copy()
    cleaned[:, :, 3] = np.where(keep & (alpha > 24), alpha, 0)
    # Recorta componentes.
    comps = components(cleaned[:, :, 3] > 40, 800)
    report = {"source": str(ALIA_SRC.relative_to(ROOT)), "components": [], "outline_pixels": int(outline.sum())}
    names = [
        "profile_right",
        "three_quarter_right",
        "front",
        "three_quarter_left",
        "flap_0",
        "flap_1",
        "flap_2",
        "flap_3",
    ]
    for i, (x0, y0, x1, y1, area) in enumerate(comps):
        pad_px = 4
        xa, ya = max(0, x0 - pad_px), max(0, y0 - pad_px)
        xb, yb = min(cleaned.shape[1], x1 + pad_px + 1), min(cleaned.shape[0], y1 + pad_px + 1)
        crop = cleaned[ya:yb, xa:xb].copy()
        name = names[i] if i < len(names) else f"extra_{i}"
        save_rgba(OUT / "alia" / f"{name}.png", crop)
        review_pair(crop, f"alia_{name}")
        report["components"].append({"name": name, "bbox": [xa, ya, xb - xa, yb - ya], "area": area})
    save_rgba(OUT / "alia_turn_wings_clean.png", cleaned)
    review_pair(cleaned, "alia_atlas_clean_try")
    return report


def herald_mask(src: np.ndarray) -> np.ndarray:
    rgb = src[:, :, :3].astype(np.int16)
    alpha = src[:, :, 3]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    # Fondo gris/blanco del atlas: claro, poco saturado, o casi blanco.
    gray = (mx > 150) & ((mx - mn) < 28)
    white = (rgb[:, :, 0] > 220) & (rgb[:, :, 1] > 220) & (rgb[:, :, 2] > 220)
    # El cristal es saturado; no entra en gray.
    fg = (alpha > 20) & ~gray & ~white
    # Cierra huecos pequeños del interior.
    pad = np.pad(fg, 1, constant_values=False)
    dil = fg | pad[1:-1, 2:] | pad[1:-1, :-2] | pad[2:, 1:-1] | pad[:-2, 1:-1]
    return dil


def extract_herald() -> dict:
    src = np.array(Image.open(HERALD_SRC).convert("RGBA"))
    mask = herald_mask(src)
    cleaned = src.copy()
    cleaned[:, :, 3] = np.where(mask, np.maximum(src[:, :, 3], 220), 0)
    comps = components(mask, 600)
    names = ["crouch", "air", "land", "front", "right", "crystal"]
    report = {"source": str(HERALD_SRC.relative_to(ROOT)), "components": []}
    for i, (x0, y0, x1, y1, area) in enumerate(comps):
        pad_px = 6
        xa, ya = max(0, x0 - pad_px), max(0, y0 - pad_px)
        xb, yb = min(cleaned.shape[1], x1 + pad_px + 1), min(cleaned.shape[0], y1 + pad_px + 1)
        crop = cleaned[ya:yb, xa:xb].copy()
        name = names[i] if i < len(names) else f"extra_{i}"
        save_rgba(OUT / "herald" / f"{name}.png", crop)
        review_pair(crop, f"herald_{name}")
        report["components"].append({"name": name, "bbox": [xa, ya, xb - xa, yb - ya], "area": area})
    save_rgba(OUT / "herald_motion_crystal_clean.png", cleaned)
    review_pair(cleaned, "herald_atlas_clean_try")
    return report


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    report = {"alia": extract_alia(), "herald": extract_herald()}
    (OUT / "extract_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
