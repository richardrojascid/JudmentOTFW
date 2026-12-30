#!/usr/bin/env python3
"""Deriva poses provisionales y máscaras de movimiento secundario de ALIA (V0.1.7).

No modifica ningún PNG existente. Uso desde la raíz del repo:
    python3 tools/build_v017_alia_layers.py

Salida en assets/characters/alia/derived_v017/:
  poses/*.png   poses provisionales derivadas de las copias sin estela.
  masks/*.png   máscaras de peso por pose (R cabello, G alas, B faldones).
                El peso es 0 en la raíz y crece hacia la punta libre.
  rig.json      lienzo, pivote y anclajes de cada pose.
"""
import json
import os
from collections import deque

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC = "assets/visual_recovery_v014/derived/"
OUT = "assets/characters/alia/derived_v017/"
PAD = 32
POSES = json.load(open("data/presentation/v014_sprite_regions.json"))["alia"]["poses"]
ATLAS = Image.open(SRC + "alia_atlas_clean.png").convert("RGBA")


def crop(name):
    x, y, w, h = POSES[name]["region"]
    return ATLAS.crop((x, y, x + w, y + h))


def rotate_arm(img, poly, pivot, degrees):
    """Gira solo el brazo extendido y la espada alrededor del hombro."""
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    arm = Image.new("RGBA", img.size)
    arm.paste(img, (0, 0), mask)
    body = img.copy()
    body.paste((0, 0, 0, 0), (0, 0), mask)
    arm = arm.rotate(-degrees, resample=Image.BICUBIC, center=pivot)
    body.alpha_composite(arm)
    return body


ARM_2 = [(158, 108), (175, 112), (307, 125), (307, 165), (200, 165), (162, 132), (156, 122)]
ARM_H = [(176, 128), (200, 140), (298, 200), (298, 240), (220, 215), (172, 150)]

a2 = Image.open(SRC + "alia_attack_2_noslash.png").convert("RGBA")
ah = Image.open(SRC + "alia_attack_heavy_noslash.png").convert("RGBA")

def lean(img, foot_y, amount):
    """Inclina hacia delante la parte alta del cuerpo sin mover los pies."""
    w, h = img.size
    k = amount / foot_y
    return img.transform(img.size, Image.AFFINE, (1, k, -amount, 0, 1, 0), resample=Image.BICUBIC)


# id: (pose base, imagen, guardar)
DERIVED = {
    "attack_2_clean": ("attack_2", a2, False),
    "attack_heavy_clean": ("attack_heavy", ah, False),
    "attack_diag_low": ("attack_2", rotate_arm(a2, ARM_2, (152, 118), 26), True),
    "attack_diag_mid": ("attack_2", rotate_arm(a2, ARM_2, (152, 118), -10), True),
    "attack_diag_high": ("attack_2", rotate_arm(a2, ARM_2, (152, 118), -38), True),
    "attack_slam": ("attack_heavy", lean(rotate_arm(ah, ARM_H, (170, 130), 16), 262, 16), True),
}


# pose: cabeza (x, y), raíz del ala (x, y), cadera (x, y), largo cabello, largo ala, largo faldón
# Coordenadas en píxeles del recorte de cada pose.
ANCHORS = {
    "idle_0": ((124, 50), (92, 92), (118, 160), 115, 105, 95),
    "idle_1": ((124, 50), (92, 92), (118, 160), 115, 105, 95),
    "idle_2": ((138, 50), (104, 92), (132, 160), 125, 115, 100),
    "idle_3": ((136, 50), (102, 92), (130, 160), 125, 115, 100),
    "run_0": ((182, 64), (140, 92), (150, 140), 165, 140, 110),
    "run_1": ((168, 70), (128, 98), (140, 145), 150, 130, 100),
    "run_2": ((186, 72), (140, 98), (150, 145), 165, 140, 105),
    "run_3": ((190, 78), (145, 104), (155, 150), 165, 140, 105),
    "jump": ((156, 58), (118, 90), (125, 135), 130, 120, 100),
    "double_jump": ((180, 40), (140, 72), (148, 112), 135, 140, 100),
    "fall": ((188, 54), (148, 84), (152, 125), 135, 150, 100),
    "land": ((186, 72), (145, 100), (150, 140), 135, 145, 95),
    "attack_1": ((148, 92), (108, 118), (130, 180), 115, 110, 110),
    "attack_2": ((152, 80), (118, 108), (135, 150), 140, 125, 120),
    "attack_heavy": ((176, 94), (138, 120), (140, 160), 160, 140, 120),
    "attack_3": ((146, 70), (108, 102), (122, 150), 110, 120, 110),
}


def poly_mask(size, poly):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    return np.array(m) > 0


def dilate(mask, r):
    im = Image.fromarray((mask * 255).astype(np.uint8))
    return np.array(im.filter(ImageFilter.MaxFilter(r * 2 + 1))) > 0


def erode(mask, r):
    im = Image.fromarray((mask * 255).astype(np.uint8))
    return np.array(im.filter(ImageFilter.MinFilter(r * 2 + 1))) > 0


def blur(a, r):
    im = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    return np.array(im.filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255.0


def components(mask, min_size):
    h, w = mask.shape
    seen = np.zeros_like(mask)
    keep = np.zeros_like(mask)
    for y0, x0 in zip(*np.nonzero(mask)):
        if seen[y0, x0]:
            continue
        q = deque([(y0, x0)])
        seen[y0, x0] = True
        cells = []
        while q:
            y, x = q.popleft()
            cells.append((y, x))
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    q.append((ny, nx))
        if len(cells) >= min_size:
            ys, xs = zip(*cells)
            keep[list(ys), list(xs)] = True
    return keep


def ramp(d, a, b):
    t = np.clip((d - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def build_mask(img, base):
    (hx, hy), (wx, wy), (px, py), lh, lw, lc = ANCHORS[base]
    arr = np.array(img).astype(np.float32)
    r, g, b, a = arr[..., 0], arr[..., 1], arr[..., 2], arr[..., 3]
    h, w = a.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    solid = a > 60
    lum = (r + g + b) / 3
    idle = base.startswith("idle")

    # Cabello: tonos cálidos claros detrás y debajo de la cabeza.
    warm = solid & (r > 105) & (r > b + 12) & (r >= g) & (g > 70)
    if idle:
        zone = (xx < hx - 14) & (yy > hy - 5) & (yy < py + 10)
        zone &= ~((xx > hx - 26) & (yy > hy + 25))
    else:
        zone = (xx < hx - 22) & (yy > hy - 40) & (yy < py - 8)
    hair = erode(dilate(warm & zone, 3), 2) & solid & zone & ~((b > r + 25))
    hair = components(hair, 150)

    # Alas: tonos azulados por encima y detrás de la raíz.
    cool = solid & (b > r + 8) & (lum > 70)
    wzone = (xx < wx + 22) & (yy < wy + (55 if idle else 30))
    if base == "attack_1":
        wzone &= ~poly_mask(img.size, [(15, 100), (40, 70), (150, 0), (175, 0), (120, 60), (120, 115), (60, 110)])
    wing = erode(dilate(cool & wzone, 3), 2) & solid & wzone & ~hair
    wing = components(wing, 150)

    # Faldones: tela oscura o rojiza detrás de la cadera.
    dark = solid & ((lum < 120) | ((r > g + 35) & (g < 110))) & ~(b > r + 45)
    if idle:
        czone = poly_mask(img.size, [(0, py - 5), (px - 22, py - 5), (px - 24, py + 40), (px - 26, h), (0, h)])
    else:
        reach = {"run_0": 60, "run_1": 55, "run_2": 50, "run_3": 60, "jump": 70, "double_jump": 70,
                 "fall": 70, "land": 45}.get(base, 60)
        czone = poly_mask(img.size, [(0, py - 15), (px - 28, py - 15), (px - 40, py + 20), (px - 62, py + reach), (0, py + reach + 10)])
    cloth = erode(dilate(dark & czone, 2), 1) & solid & czone & ~hair & ~wing & ~(b > r + 45)
    cloth = components(cloth, 120)

    rigid = solid & ~hair & ~wing & ~cloth
    rigid = components(erode(rigid, 1), 60)
    # Cerca de una parte rígida el peso cae para que no se abra ni se doble.
    free = 1.0 - blur(dilate(rigid, 3).astype(np.float32), 7)
    free = np.clip(free * 1.6 - 0.2, 0, 1)

    def field(mask, root, length, start):
        d = np.hypot(xx - root[0], yy - root[1])
        wgt = ramp(d, start, length) ** 1.2
        area = blur(dilate(mask, 10).astype(np.float32), 6)
        return area * wgt * free

    fh = field(hair, (hx, hy), lh, 30)
    fw = field(wing, (wx, wy), lw, 25)
    fc = field(cloth, (px, py), lc, 35)
    total = fh + fw + fc
    norm = np.maximum(total, 1.0)
    fh, fw, fc = fh / norm, fw / norm, fc / norm

    out = np.stack([fh, fw, fc], -1)
    return (np.clip(out, 0, 1) * 255).astype(np.uint8), (hair, wing, cloth)


def main():
    os.makedirs(OUT + "poses", exist_ok=True)
    os.makedirs(OUT + "masks", exist_ok=True)
    rig = {"provisional": True, "pad": PAD, "poses": {}}
    items = [(n, n, crop(n), None) for n in POSES]
    for n, (base, img, save) in DERIVED.items():
        path = None
        if save:
            path = OUT + "poses/" + n + ".png"
            img.save(path)
        items.append((n, base, img, path))
    for name, base, img, path in items:
        mask, _ = build_mask(img, base)
        full = np.pad(mask, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
        Image.fromarray(full, "RGB").save(OUT + "masks/" + name + ".png")
        head, wing, hip = ANCHORS[base][:3]
        entry = {
            "base": base,
            "mask": "res://" + OUT + "masks/" + name + ".png",
            "head": list(head), "wing": list(wing), "hip": list(hip),
        }
        if path:
            entry["texture"] = "res://" + path
        rig["poses"][name] = entry
    with open(OUT + "rig.json", "w") as f:
        json.dump(rig, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
