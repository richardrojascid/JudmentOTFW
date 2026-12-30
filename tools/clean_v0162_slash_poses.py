#!/usr/bin/env python3
"""Deriva poses de ataque sin la estela pintada para el combo ligero (V0.1.6.2).
No modifica el atlas original. Uso: python3 tools/clean_v0162_slash_poses.py"""
import json, math
from PIL import Image, ImageDraw, ImageChops

ROOT = "assets/visual_recovery_v014/derived/"
poses = json.load(open("data/presentation/v014_sprite_regions.json"))["alia"]["poses"]
atlas = Image.open(ROOT + "alia_atlas_clean.png").convert("RGBA")


def crop(name):
    x, y, w, h = poses[name]["region"]
    return atlas.crop((x, y, x + w, y + h))


def erase(img, poly):
    mask = Image.new("L", img.size, 255)
    ImageDraw.Draw(mask).polygon(poly, fill=0)
    img.putalpha(ImageChops.multiply(img.getchannel("A"), mask))


def blade(img, a, b, half):
    d = ImageDraw.Draw(img)
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dy)
    nx, ny = -dy / n, dx / n
    m = (a[0] + dx * 0.8, a[1] + dy * 0.8)

    def shape(k, shift=0.0):
        o = (nx * shift, ny * shift)
        return [(a[0] + o[0] + nx * k, a[1] + o[1] + ny * k), (m[0] + o[0] + nx * k * 0.8, m[1] + o[1] + ny * k * 0.8), b,
                (m[0] + o[0] - nx * k * 0.8, m[1] + o[1] - ny * k * 0.8), (a[0] + o[0] - nx * k, a[1] + o[1] - ny * k)]
    d.polygon(shape(half), fill=(52, 120, 190, 255))
    d.polygon(shape(half * 0.65), fill=(120, 205, 240, 255))
    d.polygon(shape(half * 0.28), fill=(225, 248, 255, 255))


# attack_2: brazo extendido. Se retira la media luna y se repone una hoja recta.
img = crop("attack_2")
erase(img, [(108, 0), (307, 0), (307, 175), (236, 175), (236, 128), (180, 118), (176, 60), (150, 52), (108, 30)])
erase(img, [(234, 120), (307, 120), (307, 175), (234, 175)])
blade(img, (232, 140), (300, 150), 7)
img.save(ROOT + "alia_attack_2_noslash.png")

# attack_heavy: se retira la media luna baja y se prolonga la hoja.
img = crop("attack_heavy")
erase(img, [(240, 170), (298, 170), (298, 250), (205, 250), (205, 232), (228, 200)])
erase(img, [(196, 228), (215, 228), (215, 246), (196, 246)])
px = img.load()
for y in range(225, 246):
    for x in range(155, 200):
        r, g, b, al = px[x, y]
        if al and b > 120 and b > r + 40:
            px[x, y] = (0, 0, 0, 0)
blade(img, (226, 184), (290, 224), 7)
img.save(ROOT + "alia_attack_heavy_noslash.png")
