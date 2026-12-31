#!/usr/bin/env python3
"""Variantes de traje y arma sobre las poses aprobadas de ALIA.

Parte del atlas limpio. No pega láminas de referencia. No cambia rostro,
pelo, alas, botas ni el tamaño de cada pose.
"""

from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ATLAS = ROOT / "assets/visual_recovery_v014/derived/alia_atlas_clean.png"
REGIONS = ROOT / "data/presentation/v014_sprite_regions.json"
RIG = ROOT / "assets/characters/alia/derived_v017/rig.json"
CLEAN = ROOT / "assets/characters/alia/derived_v017/poses"
OUT = ROOT / "assets/v0114/alia"

POSES = [
    "idle_0", "idle_1", "idle_2", "idle_3",
    "run_0", "run_1", "run_2", "run_3",
    "jump", "double_jump", "fall", "land",
    "attack_1", "attack_2", "attack_3", "attack_heavy",
    "attack_2_clean", "attack_heavy_clean",
    "attack_diag_low", "attack_diag_mid", "attack_diag_high",
    "attack_rise_low", "attack_rise_top",
    "attack_lower_high", "attack_lower_mid", "attack_lower_low",
    "attack_slam",
]

PALE = [
    (118, 92, 96, 255),
    (148, 118, 118, 255),
    (176, 146, 142, 255),
    (200, 172, 164, 255),
    (220, 196, 186, 255),
    (236, 216, 204, 255),
    (246, 232, 220, 255),
]
LACE = (118, 32, 44, 255)
LACE_LIT = (156, 48, 58, 255)


def load_pose(name: str) -> Image.Image:
    clean = CLEAN / f"{name}.png"
    if clean.exists():
        return Image.open(clean).convert("RGBA")
    meta = json.loads(REGIONS.read_text())
    x, y, w, h = meta["alia"]["poses"][name]["region"]
    return Image.open(ATLAS).convert("RGBA").crop((x, y, x + w, y + h))


def rig_entry(name: str) -> dict:
    poses = json.loads(RIG.read_text())["poses"]
    if name in poses:
        return poses[name]
    return poses.get(name.replace("_clean", ""), {})


def cyan(p) -> bool:
    r, g, b, a = p
    return a > 40 and b > 108 and g > 70 and b > r + 12 and b >= g - 8


def wingish(p) -> bool:
    r, g, b, a = p
    return a > 40 and b > 130 and g > 115 and b >= r - 6


def hair(p) -> bool:
    r, g, b, a = p
    return a > 40 and r > 148 and g > 118 and b > 78 and r + 8 >= g and g + 20 >= b


def skin(p) -> bool:
    r, g, b, a = p
    return a > 40 and r > 130 and 80 < g < 200 and 60 < b < 175 and r > b + 12 and r >= g - 6


def coat(p) -> bool:
    r, g, b, a = p
    return a > 40 and 36 < r < 190 and r > g + 28 and r > b + 16 and g < 110


def sleeve(p) -> bool:
    r, g, b, a = p
    # La manga es blanca cálida. El brillo cian de la hoja no cuenta.
    return a > 40 and r > 208 and g > 196 and b > 180 and r + 6 >= b and abs(r - g) < 22 and abs(g - b) < 28


def outline(p) -> bool:
    r, g, b, a = p
    return a > 40 and max(r, g, b) < 36


def metal(p) -> bool:
    r, g, b, a = p
    if a < 40 or hair(p) or skin(p) or coat(p) or sleeve(p) or wingish(p) or cyan(p):
        return False
    lum = (r + g + b) / 3.0
    # Hoja clara, no el ala: el ala tira a azul.
    return lum > 168 and b <= r + 18 and abs(r - g) < 36 and abs(g - b) < 40


def components(im: Image.Image, pred) -> list[list[tuple[int, int]]]:
    px = im.load()
    w, h = im.size
    seen: set[tuple[int, int]] = set()
    comps: list[list[tuple[int, int]]] = []
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or not pred(px[x, y]):
                continue
            stack = [(x, y)]
            seen.add((x, y))
            cells: list[tuple[int, int]] = []
            while stack:
                cx, cy = stack.pop()
                cells.append((cx, cy))
                for oy in (-1, 0, 1):
                    for ox in (-1, 0, 1):
                        nx, ny = cx + ox, cy + oy
                        if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and pred(px[nx, ny]):
                            seen.add((nx, ny))
                            stack.append((nx, ny))
            comps.append(cells)
    comps.sort(key=len, reverse=True)
    return comps


def blade_tone(p) -> bool:
    r, g, b, a = p
    if a < 28 or hair(p) or skin(p) or coat(p) or sleeve(p):
        return False
    if cyan(p):
        return True
    lum = (r + g + b) / 3.0
    # Brillo de la hoja y halo azul, sin el traje.
    return lum > 150 and b >= r - 4 and b > 140 and g > 120


def wing_pixels(im: Image.Image, name: str) -> set[tuple[int, int]]:
    """Ala: mancha cian que nace en el ancla y no baja a la espada."""
    px = im.load()
    w, h = im.size
    entry = rig_entry(name)
    wing_at = entry.get("wing") or [w * 0.4, h * 0.3]
    hip = entry.get("hip") or [w * 0.55, h * 0.55]
    ax, ay = float(wing_at[0]), float(wing_at[1])
    hip_y = float(hip[1])
    seeds = []
    for y in range(h):
        for x in range(w):
            if (x - ax) ** 2 + (y - ay) ** 2 > 34 ** 2:
                continue
            if cyan(px[x, y]) or wingish(px[x, y]):
                seeds.append((x, y))
    if not seeds:
        return set()
    seen = set(seeds)
    stack = list(seeds)
    while stack:
        x, y = stack.pop()
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                nx, ny = x + ox, y + oy
                if not (0 <= nx < w and 0 <= ny < h) or (nx, ny) in seen:
                    continue
                # El ala queda detrás y arriba. La hoja cruza la cadera.
                if ny > hip_y + 6:
                    continue
                if (nx - ax) ** 2 + (ny - ay) ** 2 > 118 ** 2:
                    continue
                p = px[nx, ny]
                if cyan(p) or wingish(p) or (p[3] > 30 and p[2] > 120 and p[2] > p[0] + 8 and p[1] > 90):
                    seen.add((nx, ny))
                    stack.append((nx, ny))
    return seen


def _axis_from_mask(mask: set[tuple[int, int]], hip) -> tuple[tuple[float, float], tuple[float, float]] | None:
    if len(mask) < 8:
        return None
    pts = list(mask)
    mx = sum(p[0] for p in pts) / len(pts)
    my = sum(p[1] for p in pts) / len(pts)
    xx = sum((p[0] - mx) ** 2 for p in pts)
    yy = sum((p[1] - my) ** 2 for p in pts)
    xy = sum((p[0] - mx) * (p[1] - my) for p in pts)
    # Eje principal de la hoja.
    ang = 0.5 * __import__("math").atan2(2 * xy, xx - yy)
    ux, uy = __import__("math").cos(ang), __import__("math").sin(ang)
    proj = [((p[0] - mx) * ux + (p[1] - my) * uy, p) for p in pts]
    lo = min(proj, key=lambda item: item[0])[1]
    hi = max(proj, key=lambda item: item[0])[1]
    hx, hy = float(hip[0]), float(hip[1])
    dlo = (lo[0] - hx) ** 2 + (lo[1] - hy) ** 2
    dhi = (hi[0] - hx) ** 2 + (hi[1] - hy) ** 2
    hand, tip = (lo, hi) if dlo <= dhi else (hi, lo)
    return (float(hand[0]), float(hand[1])), (float(tip[0]), float(tip[1]))


def sleeve_anchor(im: Image.Image, mask: set[tuple[int, int]]) -> tuple[float, float] | None:
    """Centro de la manga blanca que no pertenece a la hoja."""
    px = im.load()
    w, h = im.size
    pts = []
    for y in range(h):
        for x in range(w):
            if (x, y) in mask:
                continue
            if sleeve(px[x, y]):
                pts.append((x, y))
    if len(pts) < 8:
        return None
    return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))


def sleeve_distance(im: Image.Image, point: tuple[float, float], mask: set[tuple[int, int]] | None = None) -> float:
    """Distancia a la manga blanca. La mano de la espada está junto a esa manga."""
    anchor = sleeve_anchor(im, mask or set())
    if anchor is None:
        return 1e9
    return ((anchor[0] - point[0]) ** 2 + (anchor[1] - point[1]) ** 2) ** 0.5


## Puño y punta medidos sobre la pose cuando el rig no trae la cadena.
## La mano queda en la guarda; la punta sigue la hoja original.
MANUAL_AXIS: dict[str, tuple[tuple[float, float], tuple[float, float]]] = {
    "run_0": ((104.0, 146.0), (6.0, 178.0)),
    "run_2": ((103.0, 123.0), (3.0, 167.0)),
    "run_3": ((112.0, 154.0), (6.0, 182.0)),
    "idle_1": ((105.0, 165.0), (161.0, 264.0)),
    "idle_2": ((112.0, 151.0), (176.0, 265.0)),
    "idle_3": ((112.0, 150.0), (175.0, 264.0)),
    "jump": ((85.0, 127.0), (3.0, 189.0)),
    "double_jump": ((102.0, 99.0), (17.0, 167.0)),
    "fall": ((106.0, 113.0), (15.0, 164.0)),
    "attack_3": ((141.0, 176.0), (229.0, 233.0)),
}


def sword_axis(im: Image.Image, name: str, mask: set[tuple[int, int]]):
    grip = rig_entry(name).get("grip")
    if grip and len(grip) >= 4:
        return (float(grip[1][0]), float(grip[1][1])), (float(grip[3][0]), float(grip[3][1]))
    if name in MANUAL_AXIS:
        return MANUAL_AXIS[name]
    if name == "attack_2":
        clean = rig_entry("attack_2_clean").get("grip")
        if clean and len(clean) >= 4:
            return (float(clean[1][0]), float(clean[1][1])), (float(clean[3][0]), float(clean[3][1]))
    if name == "attack_heavy":
        clean = rig_entry("attack_heavy_clean").get("grip")
        if clean and len(clean) >= 4:
            return (float(clean[1][0]), float(clean[1][1])), (float(clean[3][0]), float(clean[3][1]))
    # Sin ancla de rig: la mano es el píxel blanco de la manga que toca la hoja.
    px = im.load()
    w, h = im.size
    head = rig_entry(name).get("head") or [w * 0.6, h * 0.2]
    sleeves = []
    for y in range(h):
        for x in range(w):
            r, gc, b, a = px[x, y]
            if a < 40 or y <= float(head[1]) + 28 or x > float(head[0]) + 8:
                continue
            if r > 228 and gc > 226 and b > 214 and abs(r - gc) < 14 and abs(gc - b) < 18:
                sleeves.append((x, y))
    if sleeves and mask:
        samples = list(mask)[::2]
        best = None
        for sx, sy in sleeves:
            for mx, my in samples:
                d = (sx - mx) ** 2 + (sy - my) ** 2
                if best is None or d < best[0]:
                    best = (d, sx, sy)
        if best is not None and best[0] <= 36:
            hand = (float(best[1]), float(best[2]))
            tip_px = max(mask, key=lambda p: (p[0] - hand[0]) ** 2 + (p[1] - hand[1]) ** 2)
            return hand, (float(tip_px[0]), float(tip_px[1]))
    hip = rig_entry(name).get("hip") or [w * 0.55, h * 0.5]
    return _axis_from_mask(mask, hip)


def sword_mask(im: Image.Image, name: str) -> set[tuple[int, int]]:
    px = im.load()
    w, h = im.size
    wing = wing_pixels(im, name)
    hip = rig_entry(name).get("hip") or [w * 0.55, h * 0.5]
    candidates = []
    for y in range(h):
        for x in range(w):
            if (x, y) in wing:
                continue
            if blade_tone(px[x, y]) or metal(px[x, y]):
                candidates.append((x, y))
    if not candidates:
        return set()
    seed_set = set(candidates)
    seen: set[tuple[int, int]] = set()
    groups: list[list[tuple[int, int]]] = []
    for start in candidates:
        if start in seen:
            continue
        stack = [start]
        seen.add(start)
        cells = []
        while stack:
            cx, cy = stack.pop()
            cells.append((cx, cy))
            for oy in (-2, -1, 0, 1, 2):
                for ox in (-2, -1, 0, 1, 2):
                    nx, ny = cx + ox, cy + oy
                    if (nx, ny) in seed_set and (nx, ny) not in seen:
                        seen.add((nx, ny))
                        stack.append((nx, ny))
        if len(cells) >= 12:
            groups.append(cells)
    if not groups:
        return set()
    grip = rig_entry(name).get("grip")
    anchor = (float(grip[1][0]), float(grip[1][1])) if grip and len(grip) > 1 else (float(hip[0]), float(hip[1]))
    # La hoja es el trazo largo. Un brillo corto junto a la cadera no gana.
    def score(cells: list[tuple[int, int]]) -> tuple:
        xs = [p[0] for p in cells]
        ys = [p[1] for p in cells]
        span = max(max(xs) - min(xs), max(ys) - min(ys))
        near = min((p[0] - anchor[0]) ** 2 + (p[1] - anchor[1]) ** 2 for p in cells)
        return (-span, -len(cells), near)
    groups.sort(key=score)
    chosen = set(groups[0])
    span0 = max(
        max(p[0] for p in groups[0]) - min(p[0] for p in groups[0]),
        max(p[1] for p in groups[0]) - min(p[1] for p in groups[0]),
    )
    for cells in groups[1:]:
        span = max(max(p[0] for p in cells) - min(p[0] for p in cells), max(p[1] for p in cells) - min(p[1] for p in cells))
        if span < 18 and span0 >= 28:
            continue
        if min((p[0] - anchor[0]) ** 2 + (p[1] - anchor[1]) ** 2 for p in cells) < 36 ** 2 and span >= 16:
            chosen.update(cells)
    doomed = set(chosen)
    grip = rig_entry(name).get("grip")
    corridor: set[tuple[int, int]] = set()
    if grip and len(grip) >= 4:
        hand = (float(grip[1][0]), float(grip[1][1]))
        tip = (float(grip[3][0]), float(grip[3][1]))
        corridor = corridor_mask(im, name, hand, tip, wing)
        doomed |= corridor
    for x, y in list(chosen):
        for oy in range(-4, 5):
            for ox in range(-4, 5):
                nx, ny = x + ox, y + oy
                if not (0 <= nx < w and 0 <= ny < h) or (nx, ny) in wing:
                    continue
                p = px[nx, ny]
                if p[3] < 24 or hair(p) or skin(p) or coat(p) or sleeve(p):
                    continue
                r, g, b, _a = p
                if blade_tone(p) or metal(p) or max(r, g, b) < 58 or (b > r + 6 and b > 80):
                    doomed.add((nx, ny))
    return {p for p in doomed if p not in wing or p in corridor}


def erase_sword(im: Image.Image, mask: set[tuple[int, int]]) -> None:
    px = im.load()
    for x, y in mask:
        px[x, y] = (0, 0, 0, 0)


def put(px, w, h, x, y, color) -> None:
    if 0 <= x < w and 0 <= y < h:
        px[x, y] = color


def stamp(im: Image.Image, a, b, color, thick: int) -> None:
    px = im.load()
    w, h = im.size
    steps = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1) * 2)
    for i in range(steps + 1):
        t = i / steps
        x = a[0] + (b[0] - a[0]) * t
        y = a[1] + (b[1] - a[1]) * t
        for oy in range(-thick, thick + 1):
            for ox in range(-thick, thick + 1):
                if ox * ox + oy * oy <= thick * thick + 1:
                    put(px, w, h, int(round(x)) + ox, int(round(y)) + oy, color)


def draw_weapon(im: Image.Image, hand, tip, kind: str) -> None:
    dx, dy = tip[0] - hand[0], tip[1] - hand[1]
    length = max((dx * dx + dy * dy) ** 0.5, 1.0)
    ux, uy = dx / length, dy / length
    nx, ny = -uy, ux
    px = im.load()
    w, h = im.size
    if kind == "dagger":
        reach = min(max(length * 0.36, 36), 52)
        end = (hand[0] + ux * reach, hand[1] + uy * reach)
        stamp(im, (hand[0] - ux * 5, hand[1] - uy * 5), end, (18, 14, 20, 255), 6)
        stamp(im, hand, end, (232, 236, 242, 255), 4)
        stamp(im, (hand[0] + ux * 4, hand[1] + uy * 4), (end[0] - ux * 2, end[1] - uy * 2), (255, 255, 255, 255), 1)
        stamp(im, (hand[0] + nx * 11, hand[1] + ny * 11), (hand[0] - nx * 11, hand[1] - ny * 11), (36, 26, 20, 255), 3)
        stamp(im, (hand[0] + nx * 9, hand[1] + ny * 9), (hand[0] - nx * 9, hand[1] - ny * 9), (204, 158, 70, 255), 2)
    elif kind == "wing_slash":
        reach = max(min(length * 0.72, 78), 54)
        steps = int(reach)
        for i in range(steps + 1):
            t = i / max(steps, 1)
            cx = hand[0] + ux * reach * t
            cy = hand[1] + uy * reach * t
            # Ala ancha: plumas oscuras y borde de corte claro.
            half = int(8 + (1.0 - abs(t - 0.42)) * 18)
            for k in range(-7, half + 1):
                x = int(round(cx + nx * k))
                y = int(round(cy + ny * k))
                if not (0 <= x < w and 0 <= y < h):
                    continue
                if k <= -6 or k >= half:
                    col = (16, 14, 22, 255)
                elif k >= half - 2:
                    col = (220, 214, 220, 255)
                elif (i // 3 + k) % 4 == 0:
                    col = (78, 92, 122, 255)
                elif k > 1:
                    col = (48, 58, 82, 255)
                else:
                    col = (28, 32, 48, 255)
                px[x, y] = col
            if i % 3 == 0 and 0.1 < t < 0.96:
                for extra in range(1, 6):
                    x = int(round(cx + nx * (half + extra) - ux * extra * 0.45))
                    y = int(round(cy + ny * (half + extra) - uy * extra * 0.45))
                    col = (168, 184, 208, 255) if extra < 4 else (20, 18, 28, 255)
                    put(px, w, h, x, y, col)
        # Empuñadura corta.
        stamp(im, (hand[0] - ux * 4, hand[1] - uy * 4), (hand[0] + ux * 8, hand[1] + uy * 8), (42, 30, 24, 255), 3)
    else:
        reach = min(max(length * 0.92, 62), 92)
        end = (hand[0] + ux * reach, hand[1] + uy * reach)
        stamp(im, hand, end, (18, 20, 28, 255), 7)
        stamp(im, hand, end, (198, 206, 216, 255), 4)
        # Dientes de sierra en un lado.
        for i in range(4, int(reach) - 2, 5):
            sx = hand[0] + ux * i + nx * 6
            sy = hand[1] + uy * i + ny * 6
            put(px, w, h, int(round(sx)), int(round(sy)), (230, 234, 240, 255))
            put(px, w, h, int(round(sx + nx)), int(round(sy + ny)), (24, 26, 34, 255))
        # Cadena colgante, eslabones grandes y legibles.
        for i in range(5):
            cx = hand[0] - ux * (2 + i * 11) - nx * (10 + (i % 2) * 7)
            cy = hand[1] - uy * (1 + i * 6) - ny * (8 + (i % 2) * 6) + i * 1.2
            for oy in range(-6, 7):
                for ox in range(-6, 7):
                    d = ox * ox + oy * oy
                    x = int(round(cx)) + ox
                    y = int(round(cy)) + oy
                    if not (0 <= x < w and 0 <= y < h):
                        continue
                    if 16 <= d <= 34:
                        px[x, y] = (214, 220, 230, 255)
                    elif 8 <= d < 16:
                        px[x, y] = (28, 32, 42, 255)


def corridor_mask(src: Image.Image, name: str, hand, tip, wing: set[tuple[int, int]]) -> set[tuple[int, int]]:
    """Borra la hoja a lo largo del eje, sin tocar ala, pelo ni cara."""
    px = src.load()
    w, h = src.size
    dx, dy = tip[0] - hand[0], tip[1] - hand[1]
    length = max((dx * dx + dy * dy) ** 0.5, 1.0)
    ux, uy = dx / length, dy / length
    doomed: set[tuple[int, int]] = set()
    steps = int(length) + 18
    for i in range(-8, steps + 1):
        cx = hand[0] + ux * i
        cy = hand[1] + uy * i
        for oy in range(-12, 13):
            for ox in range(-12, 13):
                if ox * ox + oy * oy > 144:
                    continue
                x, y = int(round(cx)) + ox, int(round(cy)) + oy
                if not (0 <= x < w and 0 <= y < h):
                    continue
                # El ala a veces cubre la hoja alzada. En el eje de la espada sí se borra.
                if (x, y) in wing and (ox * ox + oy * oy) > 121:
                    continue
                p = px[x, y]
                if p[3] < 20 or hair(p) or skin(p) or coat(p) or sleeve(p):
                    continue
                r, g, b, _a = p
                bright = r > 190 and g > 190 and b > 190
                if blade_tone(p) or metal(p) or max(r, g, b) < 62 or (b > r + 4 and b > 70) or bright:
                    doomed.add((x, y))
    return doomed


def drop_trail(im: Image.Image, src: Image.Image, name: str) -> None:
    """Quita la estela suelta de la hoja. No toca pelo, ala, cara ni botas."""
    px = im.load()
    sp = src.load()
    w, h = im.size
    head = rig_entry(name).get("head") or [w * 0.6, h * 0.2]
    hx, hy = int(head[0]), int(head[1])
    seen = [[False] * w for _ in range(h)]
    groups: list[list[tuple[int, int]]] = []
    for y in range(h):
        for x in range(w):
            if seen[y][x] or px[x, y][3] < 28:
                continue
            stack = [(x, y)]
            seen[y][x] = True
            cells: list[tuple[int, int]] = []
            while stack:
                cx, cy = stack.pop()
                cells.append((cx, cy))
                for oy in (-1, 0, 1):
                    for ox in (-1, 0, 1):
                        nx, ny = cx + ox, cy + oy
                        if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and px[nx, ny][3] >= 28:
                            seen[ny][nx] = True
                            stack.append((nx, ny))
            groups.append(cells)
    if not groups:
        return
    groups.sort(key=len, reverse=True)
    keep = groups[0]
    for cells in groups:
        if any(abs(x - hx) <= 10 and abs(y - hy) <= 10 for x, y in cells):
            keep = cells
            break
    keep_set = set(keep)
    for cells in groups:
        if cells is keep or set(cells) == keep_set:
            continue
        protected_bits = 0
        blade_bits = 0
        for x, y in cells:
            p = sp[x, y]
            if hair(p) or skin(p) or wingish(p) or cyan(p) and y < hy + 40:
                protected_bits += 1
            if blade_tone(p) or metal(p) or cyan(p) or (p[3] > 40 and p[0] > 180 and p[1] > 180 and p[2] > 180):
                blade_bits += 1
        if protected_bits > 2:
            continue
        if blade_bits >= max(3, len(cells) // 3) or len(cells) <= 18:
            for x, y in cells:
                if not hair(sp[x, y]) and not skin(sp[x, y]) and not wingish(sp[x, y]):
                    px[x, y] = (0, 0, 0, 0)


def scrub_slash_and_blade(im: Image.Image, src: Image.Image, name: str, hand) -> None:
    """Quita la estela blanca del tajo y restos de la hoja celestial.
    El clasificador de pelo también marca el blanco del tajo, así que la estela
    se reconoce por color y distancia, no por hair().
    """
    px = im.load()
    sp = src.load()
    w, h = im.size
    wing = wing_pixels(src, name)
    head = rig_entry(name).get("head") or [w * 0.6, h * 0.2]
    hx, hy = float(head[0]), float(head[1])
    sleeve_at = sleeve_anchor(src, set())
    for y in range(h):
        for x in range(w):
            if (x, y) in wing:
                continue
            p = sp[x, y]
            if p[3] < 24 or skin(p) or coat(p):
                continue
            if (x - hx) ** 2 + (y - hy) ** 2 < 26 ** 2:
                continue
            near_white = p[0] > 214 and p[1] > 214 and p[2] > 204
            pale_slash = p[2] > 180 and p[1] > 170 and p[0] > 150 and p[2] + 6 >= p[0]
            if not (near_white or pale_slash or blade_tone(p) or metal(p)):
                continue
            if sleeve_at is not None:
                ds = (x - sleeve_at[0]) ** 2 + (y - sleeve_at[1]) ** 2
                # La manga blanca se queda. La estela empieza más lejos.
                if ds < 26 ** 2 and near_white:
                    continue
            if (x - hand[0]) ** 2 + (y - hand[1]) ** 2 < 12 ** 2 and sleeve(p):
                continue
            # Pelo rubio de verdad: cálido y no casi blanco.
            if hair(p) and not near_white and p[0] > p[2] + 8:
                continue
            px[x, y] = (0, 0, 0, 0)


def restore_hair_and_sleeve(im: Image.Image, src: Image.Image, name: str) -> None:
    """Devuelve el pelo y la manga. El blanco del tajo no está unido a esa masa."""
    px = im.load()
    sp = src.load()
    w, h = src.size
    head = rig_entry(name).get("head") or [w * 0.6, h * 0.2]
    hx, hy = int(head[0]), int(head[1])
    seeds: list[tuple[int, int]] = []
    for y in range(max(0, hy - 28), min(h, hy + 36)):
        for x in range(max(0, hx - 36), min(w, hx + 28)):
            p = sp[x, y]
            if p[3] < 40:
                continue
            warm = p[0] > p[2] + 10 and p[0] > 140
            if warm and (hair(p) or skin(p)):
                seeds.append((x, y))
    sleeve_at = sleeve_anchor(src, set())
    if sleeve_at is not None:
        seeds.append((int(sleeve_at[0]), int(sleeve_at[1])))
    seen = set(seeds)
    stack = list(seeds)
    while stack:
        x, y = stack.pop()
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                nx, ny = x + ox, y + oy
                if not (0 <= nx < w and 0 <= ny < h) or (nx, ny) in seen:
                    continue
                p = sp[nx, ny]
                if p[3] < 36:
                    continue
                warm = p[0] > p[2] + 8 and p[0] > 130 and p[1] > 90
                pale_hair = p[0] > 200 and p[1] > 180 and p[0] + 4 >= p[2] and p[0] > p[2]
                cloth = sleeve(p) and sleeve_at is not None and (nx - sleeve_at[0]) ** 2 + (ny - sleeve_at[1]) ** 2 < 34 ** 2
                if warm or pale_hair or cloth or skin(p):
                    seen.add((nx, ny))
                    stack.append((nx, ny))
    for x, y in seen:
        if 0 <= x < w and 0 <= y < h:
            px[x, y] = sp[x, y]


def armed(src: Image.Image, name: str, kind: str) -> Image.Image:
    im = src.copy()
    mask = sword_mask(src, name)
    axis = sword_axis(src, name, mask)
    if axis is None:
        return im
    wing = wing_pixels(src, name)
    mask |= corridor_mask(src, name, axis[0], axis[1], wing)
    if len(mask) < 12:
        return im
    erase_sword(im, mask)
    drop_trail(im, src, name)
    scrub_slash_and_blade(im, src, name, axis[0])
    restore_hair_and_sleeve(im, src, name)
    restore_wing_off_blade(im, src, name, axis[0], axis[1])
    draw_weapon(im, axis[0], axis[1], kind)
    return im


def restore_wing_off_blade(im: Image.Image, src: Image.Image, name: str, hand, tip) -> None:
    """Devuelve el ala, salvo los píxeles que pertenecen a la hoja que la cruza."""
    px = im.load()
    sp = src.load()
    wing = wing_pixels(src, name)
    dx, dy = tip[0] - hand[0], tip[1] - hand[1]
    length = max((dx * dx + dy * dy) ** 0.5, 1.0)
    ux, uy = dx / length, dy / length
    for x, y in wing:
        vx, vy = x - hand[0], y - hand[1]
        along = vx * ux + vy * uy
        dist = abs(vx * uy - vy * ux)
        p = sp[x, y]
        on_blade = -8 <= along <= length + 14 and dist <= 12
        if on_blade and (blade_tone(p) or metal(p) or cyan(p) or p[0] > 200):
            continue
        if on_blade and dist <= 6:
            continue
        px[x, y] = p


def boot_pixel(p) -> bool:
    r, g, b, a = p
    if a < 40 or hair(p) or skin(p) or sleeve(p) or wingish(p) or cyan(p):
        return False
    lum = (r + g + b) / 3.0
    return lum < 78 and abs(r - g) < 22 and abs(g - b) < 26 and r < 96


def dress_like(p) -> bool:
    if p[3] < 40 or hair(p) or skin(p) or wingish(p) or cyan(p) or sleeve(p) or outline(p):
        return False
    if coat(p):
        return True
    if boot_pixel(p):
        return False
    r, g, b, _a = p
    lum = (r + g + b) / 3.0
    if lum > 118 or lum < 28:
        return False
    # Tela oscura del vestido: gris, azul o vino, no la media negra.
    return (b + 8 >= r and g < 120) or (r > g + 8 and r > b and g < 100)


def flood_dress(im: Image.Image, hip: int) -> set[tuple[int, int]]:
    px = im.load()
    w, h = im.size
    seeds = []
    for y in range(max(0, hip - 8), min(h, hip + 36)):
        for x in range(w):
            if dress_like(px[x, y]):
                seeds.append((x, y))
    seen = set(seeds)
    stack = list(seeds)
    while stack:
        x, y = stack.pop()
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                nx, ny = x + ox, y + oy
                if not (0 <= nx < w and 0 <= ny < h) or (nx, ny) in seen:
                    continue
                if ny > hip + 78 or ny < hip - 28:
                    continue
                if dress_like(px[nx, ny]):
                    seen.add((nx, ny))
                    stack.append((nx, ny))
    return seen


def _ramp(p, dark: tuple[int, int, int], lit: tuple[int, int, int]) -> tuple[int, int, int, int]:
    lum = (p[0] + p[1] + p[2]) / 3.0
    t = max(0.0, min(1.0, lum / 140.0))
    return (
        int(round(dark[0] + (lit[0] - dark[0]) * t)),
        int(round(dark[1] + (lit[1] - dark[1]) * t)),
        int(round(dark[2] + (lit[2] - dark[2]) * t)),
        p[3],
    )


def ritual(src: Image.Image, name: str) -> Image.Image:
    """Traje de gala sobre la silueta aprobada.
    Solo recolorea tela y abrigo. Conserva sombreado, rostro, pelo, alas,
    mangas, piernas, botas, espada y el tamaño de la pose.
    """
    im = src.copy()
    sp = src.load()
    px = im.load()
    w, h = src.size
    hip = int((rig_entry(name).get("hip") or [0, h * 0.55])[1])
    head = rig_entry(name).get("head") or [w * 0.6, h * 0.2]
    face_limit = int(head[1]) + 16
    wing = wing_pixels(src, name)
    for y in range(h):
        for x in range(w):
            p = sp[x, y]
            if p[3] < 28 or y < face_limit or (x, y) in wing:
                continue
            if hair(p) or skin(p) or wingish(p) or cyan(p) or sleeve(p) or blade_tone(p) or metal(p):
                continue
            if boot_pixel(p) and y > hip + 10:
                continue
            if coat(p):
                # El abrigo rojo pasa a plata oscura, con el mismo pliegue.
                px[x, y] = _ramp(p, (46, 50, 62), (198, 206, 220))
            elif dress_like(p) and face_limit <= y <= hip + 30:
                # El corpiño conserva el sombreado y pasa a vino profundo.
                px[x, y] = _ramp(p, (42, 16, 28), (132, 58, 74))
    return im


def save(im: Image.Image, outfit: str, weapon: str, name: str) -> None:
    folder = OUT / outfit / weapon
    folder.mkdir(parents=True, exist_ok=True)
    im.save(folder / f"{name}.png")


def main() -> None:
    for name in POSES:
        src = load_pose(name)
        ritual_src = ritual(src, name)
        save(ritual_src, "ritual", "blade", name)
        for kind in ("dagger", "wing_slash", "chain_sword"):
            save(armed(src, name, kind), "default", kind, name)
            save(armed(ritual_src, name, kind), "ritual", kind, name)
        mask = sword_mask(src, name)
        print(name, "sword", len(mask), "axis", sword_axis(src, name, mask))


if __name__ == "__main__":
    main()
