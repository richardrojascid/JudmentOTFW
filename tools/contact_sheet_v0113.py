#!/usr/bin/env python3
"""Hoja de contacto de las poses de carrera que siguen en el atlas aprobado."""
from __future__ import annotations

import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ATLAS = os.path.join(ROOT, "assets/visual_recovery_v014/derived/alia_atlas_clean.png")
MANIFEST = os.path.join(ROOT, "data/presentation/v014_sprite_regions.json")
OUT = os.environ.get("V0113_SHEET", "/tmp/v0113-hoja-contacto-carrera.png")


def main() -> None:
    atlas = Image.open(ATLAS).convert("RGBA")
    data = json.load(open(MANIFEST, encoding="utf-8"))
    poses = data["alia"]["poses"]
    names = ["run_0", "run_1", "run_2", "run_3"]
    cell_w, cell_h = 250, 310
    sheet = Image.new("RGBA", (cell_w * 4 + 24, cell_h + 78), (12, 10, 16, 255))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default()
    draw.text((12, 8), "V0.1.13  poses de carrera del atlas aprobado  |  no hay poses nuevas integradas", fill=(230, 220, 200, 255), font=font)
    draw.text((12, 24), "run_0..run_3: una sola zancada, la misma pierna adelantada. Sin espejo ni poses inventadas.", fill=(196, 176, 150, 255), font=font)
    for i, name in enumerate(names):
        pose = poses[name]
        x, y, w, h = pose["region"]
        crop = atlas.crop((x, y, x + w, y + h))
        px = 12 + i * cell_w + (cell_w - w) // 2
        py = 48 + (250 - h)
        sheet.paste(crop, (px, py), crop)
        pivot = pose.get("pivot", [x + w * 0.5, y + h])
        draw.text((12 + i * cell_w, cell_h + 36), "%s  region=%s  pivot=%s" % (name, pose["region"], pivot), fill=(220, 210, 190, 255), font=font)
    sheet.convert("RGB").save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
