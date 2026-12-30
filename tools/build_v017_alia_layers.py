#!/usr/bin/env python3
"""Deriva poses provisionales y máscaras de movimiento secundario de ALIA (V0.1.7).

No modifica ningún PNG existente. Uso desde la raíz del repo:
    python3 tools/build_v017_alia_layers.py

Salida en assets/characters/alia/derived_v017/:
  poses/*.png   poses provisionales derivadas de las copias sin estela.
  masks/*.png   máscaras de peso por pose (R cabello, G alas, B faldones).
                El peso es 0 en la raíz y crece hacia la punta libre.
  rig.json      lienzo, pivote y anclajes de cada pose. "grip" es la cadena
                hombro, puño, guarda y punta de la espada.
"""
import json
import math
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


def poly_mask(size, poly):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    return np.array(m) > 0


def _rot(p, c, deg):
    a = math.radians(deg)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a))


def _spin(arr, c, deg, shift=(0.0, 0.0)):
    """Gira y traslada con alfa premultiplicado para no dejar bordes oscuros."""
    a = math.radians(deg)
    co, si = math.cos(a), math.sin(a)
    ox, oy = c[0] + shift[0], c[1] + shift[1]
    inv = (co, si, c[0] - co * ox - si * oy, -si, co, c[1] + si * ox - co * oy)
    im = Image.fromarray(arr, "RGBA").convert("RGBa")
    return im.transform(im.size, Image.AFFINE, inv, resample=Image.BICUBIC).convert("RGBA")


def _cut(arr, m):
    o = arr.copy()
    o[~m] = 0
    return o


def _disc(size, c, r):
    yy, xx = np.mgrid[0:size[1], 0:size[0]]
    return np.hypot(xx - c[0], yy - c[1]) <= r


def _blade(size, a, b, half=7.0, ss=4):
    """Hoja recta suavizada, con el dibujo de las copias sin estela."""
    im = Image.new("RGBA", (size[0] * ss, size[1] * ss))
    d = ImageDraw.Draw(im)
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dy)
    nx, ny = -dy / n, dx / n
    m = (a[0] + dx * 0.8, a[1] + dy * 0.8)
    for k, col in ((half, (52, 120, 190, 255)), (half * 0.65, (120, 205, 240, 255)), (half * 0.28, (225, 248, 255, 255))):
        pts = [(a[0] + nx * k, a[1] + ny * k), (m[0] + nx * k * .8, m[1] + ny * k * .8), b,
               (m[0] - nx * k * .8, m[1] - ny * k * .8), (a[0] - nx * k, a[1] - ny * k)]
        d.polygon([(x * ss, y * ss) for x, y in pts], fill=col)
    return im.convert("RGBa").resize(size, Image.BOX).convert("RGBA")


def _back(a, b, k):
    n = math.hypot(b[0] - a[0], b[1] - a[1])
    return (a[0] - (b[0] - a[0]) / n * k, a[1] - (b[1] - a[1]) / n * k)


# Brazo de attack_2, en píxeles del recorte.
A2_ARM = [(163, 100), (307, 100), (307, 165), (200, 165), (163, 132), (161, 124), (160, 118)]
A2_JOINT, A2_GRIP, A2_B0, A2_B1 = (163, 117), (212, 134), (232, 140), (300, 150)
A2_FIST = [(204, 122), (212, 122), (220, 128), (221, 139), (214, 143), (206, 140), (204, 132)]
A2_POMMEL = [(184, 130), (197, 131), (204, 132), (204, 140), (184, 140)]
A2_GUARD = [(219, 122), (307, 122), (307, 165), (212, 165), (212, 143), (221, 139)]


def arm2(img, shoulder, wrist=0.0):
    """Gira el brazo de attack_2 en el hombro y la espada dentro del puño.
    Devuelve la imagen y la cadena hombro, puño, guarda y punta."""
    size = img.size
    arr = np.array(img)
    arm_m = poly_mask(size, A2_ARM)
    body = _cut(arr, ~arm_m)
    arm = _cut(arr, arm_m)
    arm[:, 233:] = 0
    # Suaviza el escalón que dejó el recorte de la estela en el borde del antebrazo.
    for x in range(180, 196):
        top = int(np.nonzero(arm[105:135, x, 3] > 100)[0][0]) + 105
        want = int(round(115 + (x - 179) * 0.38))
        for y in range(want, top + 1):
            arm[y, x] = arm[top + 2, x]
    pommel, guard, fist = poly_mask(size, A2_POMMEL), poly_mask(size, A2_GUARD), poly_mask(size, A2_FIST)
    # Con la muñeca muy doblada el pomo asomaría suelto bajo el antebrazo.
    sword = _cut(arm, guard | fist | (pommel if abs(wrist) <= 10 else np.zeros_like(pommel)))
    limb = _cut(arm, ~(pommel | guard))
    # El antebrazo se prolonga bajo el hombro para que la unión no se abra.
    col = limb[111:124, 168].copy()
    for k in range(1, 13):
        sh = int(round(k * 0.35))
        cut = max(0, k - 5)
        limb[111 - sh + cut:124 - sh - cut, 168 - k] = col[cut:13 - cut]
    grip = _rot(A2_GRIP, A2_JOINT, shoulder)
    shift = (grip[0] - A2_GRIP[0], grip[1] - A2_GRIP[1])
    total = shoulder + wrist

    def tf(p):
        q = _rot(p, A2_GRIP, total)
        return (q[0] + shift[0], q[1] + shift[1])

    out = Image.fromarray(body, "RGBA")
    out.alpha_composite(_blade(size, tf(_back(A2_B0, A2_B1, 2)), tf(A2_B1)))
    out.alpha_composite(_spin(sword, A2_GRIP, total, shift))
    out.alpha_composite(_spin(limb, A2_JOINT, shoulder))
    # El puño original queda encima y envuelve la empuñadura.
    out.alpha_composite(_spin(_cut(arm, fist), A2_JOINT, shoulder))
    out.alpha_composite(Image.fromarray(_cut(body, _disc(size, (156, 114), 9)), "RGBA"))
    return out, [A2_JOINT, grip, tf(A2_B0), tf(A2_B1)]


# Brazo de attack_heavy.
AH_ARM = [(183, 124), (200, 138), (298, 200), (298, 240), (220, 215), (204, 180), (196, 168), (176, 146), (176, 136)]
AH_JOINT, AH_GRIP, AH_B0, AH_B1 = (180, 138), (211, 169), (226, 184), (290, 224)


def armh(img, degrees, foot_y=262, amount=16):
    """Gira el brazo de attack_heavy e inclina el cuerpo sin mover los pies."""
    size = img.size
    arr = np.array(img)
    arm_m = poly_mask(size, AH_ARM)
    yy, xx = np.mgrid[0:size[1], 0:size[0]]
    body = _cut(arr, ~arm_m)
    arm = _cut(arr, arm_m)
    dx, dy = AH_B1[0] - AH_B0[0], AH_B1[1] - AH_B0[1]
    n = math.hypot(dx, dy)
    along = ((xx - AH_B0[0]) * dx + (yy - AH_B0[1]) * dy) / n
    arm[along > 1.5] = 0
    # Solo el arranque del antebrazo se prolonga bajo el hombro.
    ext = _spin(_cut(arm, xx < 192), AH_JOINT, 0, (-4, -4))
    limb = Image.new("RGBA", size)
    limb.alpha_composite(_blade(size, _back(AH_B0, AH_B1, 2), AH_B1))
    limb.alpha_composite(ext)
    limb.alpha_composite(Image.fromarray(arm, "RGBA"))
    out = Image.fromarray(body, "RGBA")
    out.alpha_composite(_spin(np.array(limb), AH_JOINT, degrees))
    out.alpha_composite(Image.fromarray(_cut(body, _disc(size, (174, 132), 9)), "RGBA"))
    k = amount / foot_y
    out = out.convert("RGBa").transform(size, Image.AFFINE, (1, k, -amount, 0, 1, 0), resample=Image.BICUBIC).convert("RGBA")
    chain = [_rot(p, AH_JOINT, degrees) for p in (AH_JOINT, AH_GRIP, AH_B0, AH_B1)]
    return out, [(x + amount - k * y, y) for x, y in chain]


def _soften(img, box):
    """Sustituye un destello blanco vertical interpolando entre los bordes de la caja."""
    arr = np.array(img).astype(np.float32)
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        for x in range(x0 + 1, x1):
            t = (x - x0) / (x1 - x0)
            fill = arr[y, x0, :3] * (1 - t) + arr[y, x1, :3] * t
            arr[y, x, :3] = np.minimum(arr[y, x, :3], fill + 6)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def _unfringe(img, box):
    """Neutraliza restos cian de la estela pintada sobre la bota."""
    arr = np.array(img).astype(np.float32)
    x0, y0, x1, y1 = box
    sub = arr[y0:y1, x0:x1]
    cold = sub[..., 2] > sub[..., 0] + 10
    v = np.minimum(sub[..., 0], 80)
    for c, k in ((0, 1.0), (1, 0.95), (2, 1.0)):
        sub[..., c] = np.where(cold, v * k, sub[..., c])
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


a2 = Image.open(SRC + "alia_attack_2_noslash.png").convert("RGBA")
a2 = _soften(a2, (113, 180, 119, 185))
ah = Image.open(SRC + "alia_attack_heavy_noslash.png").convert("RGBA")
ah = _unfringe(_soften(ah, (113, 178, 120, 186)), (170, 215, 200, 250))

# Cadena hombro, puño, guarda y punta de cada pose de J y K.
GRIPS = {
    "run_1": [(130, 110), (97, 132), (82, 138), (10, 168)],
    "land": [(150, 104), (110, 139), (98, 146), (12, 196)],
    "attack_1": [(105, 103), (51, 85), (60, 75), (140, 15)],
    "idle_0": [(116, 90), (100, 150), (106, 164), (158, 264)],
    "attack_2_clean": [A2_JOINT, A2_GRIP, A2_B0, A2_B1],
    "attack_heavy_clean": [AH_JOINT, AH_GRIP, AH_B0, AH_B1],
}

# id: (pose base, imagen, guardar)
DERIVED = {
    "attack_2_clean": ("attack_2", a2, True),
    "attack_heavy_clean": ("attack_heavy", ah, True),
}
for _name, _base, (_img, _chain) in [
    ("attack_diag_low", "attack_2", arm2(a2, 28)),
    ("attack_diag_mid", "attack_2", arm2(a2, -10)),
    ("attack_diag_high", "attack_2", arm2(a2, -40, -1)),
    ("attack_rise_low", "attack_2", arm2(a2, 28, 12)),
        ("attack_rise_top", "attack_2", arm2(a2, -48, -32)),
    ("attack_lower_high", "attack_2", arm2(a2, -30, -12)),
    ("attack_lower_mid", "attack_2", arm2(a2, 2, 8)),
    ("attack_lower_low", "attack_2", arm2(a2, 30, 28)),
    ("attack_slam", "attack_heavy", armh(ah, 16)),
]:
    DERIVED[_name] = (_base, _img, True)
    GRIPS[_name] = _chain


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


def polypoly_mask(size, poly):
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


def buildpoly_mask(img, base):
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
        wzone &= ~polypoly_mask(img.size, [(15, 100), (40, 70), (150, 0), (175, 0), (120, 60), (120, 115), (60, 110)])
    wing = erode(dilate(cool & wzone, 3), 2) & solid & wzone & ~hair
    wing = components(wing, 150)

    # Faldones: tela oscura o rojiza detrás de la cadera.
    dark = solid & ((lum < 120) | ((r > g + 35) & (g < 110))) & ~(b > r + 45)
    if idle:
        czone = polypoly_mask(img.size, [(0, py - 5), (px - 22, py - 5), (px - 24, py + 40), (px - 26, h), (0, h)])
    else:
        reach = {"run_0": 60, "run_1": 55, "run_2": 50, "run_3": 60, "jump": 70, "double_jump": 70,
                 "fall": 70, "land": 45}.get(base, 60)
        czone = polypoly_mask(img.size, [(0, py - 15), (px - 28, py - 15), (px - 40, py + 20), (px - 62, py + reach), (0, py + reach + 10)])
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
        mask, _ = buildpoly_mask(img, base)
        full = np.pad(mask, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
        Image.fromarray(full, "RGB").save(OUT + "masks/" + name + ".png")
        head, wing, hip = ANCHORS[base][:3]
        entry = {
            "base": base,
            "mask": "res://" + OUT + "masks/" + name + ".png",
            "head": list(head), "wing": list(wing), "hip": list(hip),
        }
        if name in GRIPS:
            entry["grip"] = [[round(x, 1), round(y, 1)] for x, y in GRIPS[name]]
        if path:
            entry["texture"] = "res://" + path
        rig["poses"][name] = entry
    with open(OUT + "rig.json", "w") as f:
        json.dump(rig, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
