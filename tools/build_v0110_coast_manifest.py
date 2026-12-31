#!/usr/bin/env python3
"""Mide las regiones reales de los atlas de la Costa (paquete V0.1.6) y escribe el catálogo V0.1.10.
Los PNG originales no se modifican. Requiere Pillow, numpy y scipy."""
import hashlib, json, os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
BASE = "assets/cinematic_coast_v016/"
ATLASES = {
    "ruins": ("atlases/gothic_ruins.png", 502,
              [["arch", "stained_wall", "tower"], ["wreck", "stairs", "lantern"]]),
    "terrain": ("atlases/platforms_foreground.png", 328,
                [["walkway", "ledge", "dock"], ["pillar", "rocks", "banner"]]),
}
# y de la superficie pisable en el atlas y márgenes laterales del borde, medidos a mano.
SURFACES = {"walkway": (146, 8, 8), "ledge": (146, 8, 8), "dock": (148, 8, 8)}
# Recortes derivados de las mismas piezas.
PARTS = {
    "walk_bay": ("terrain", [82, 126, 370, 166]),
    "walk_bay_b": ("terrain", [296, 126, 354, 166]),
    "walk_cap_l": ("terrain", [6, 126, 90, 182]),
    "walk_cap_r": ("terrain", [636, 126, 80, 182]),
    "masonry": ("terrain", [96, 196, 190, 94]),
    "block": ("terrain", [1186, 222, 150, 84]),
    "deck": ("terrain", [1268, 128, 420, 90]),
    "chain": ("terrain", [1288, 560, 22, 236]),
    "cloth": ("terrain", [1466, 486, 198, 366]),
}
ANCHORS = {"lantern": [1407, 701], "stained_wall": [822, 250]}


def sha(path):
    return hashlib.sha256(open(os.path.join(ROOT, BASE, path), "rb").read()).hexdigest()


def regions(path, split, names):
    alpha = np.array(Image.open(os.path.join(ROOT, BASE, path)))[:, :, 3]
    solid = alpha > 40
    out = {}
    for row, (y0, y1) in enumerate([(0, split), (split, alpha.shape[0])]):
        band = solid[y0:y1]
        labels, _ = ndimage.label(ndimage.binary_dilation(band, iterations=6))
        boxes = []
        for i, sl in enumerate(ndimage.find_objects(labels)):
            if (labels[sl] == i + 1).sum() < 2000:
                continue
            ys, xs = np.nonzero(band[sl] & (labels[sl] == i + 1))
            boxes.append((sl[1].start + xs.min(), y0 + sl[0].start + ys.min(),
                          sl[1].start + xs.max() + 1, y0 + sl[0].start + ys.max() + 1))
        boxes.sort()
        assert len(boxes) == 3, boxes
        for name, (x0, t, x1, b) in zip(names[row], boxes):
            x0, t, x1, b = int(x0), int(t), int(x1), int(b)
            foot = np.nonzero(solid[b - 12:b, x0:x1].any(0))[0]
            pivot = [int(x0 + (foot.min() + foot.max()) / 2), b - 4]
            info = {"region": [x0, t, x1 - x0, b - t], "pivot": pivot}
            if name in SURFACES:
                sy, l, r = SURFACES[name]
                info["surface"] = [x0 + l, sy, x1 - x0 - l - r]
                info["pivot"] = [x0 + l, sy]
            if name == "banner":
                info["pivot"] = [1265, 475]
            if name in ANCHORS:
                info["light"] = ANCHORS[name]
            out[name] = info
    return out


def main():
    files = ["backgrounds/coast_panorama.png", "atlases/gothic_ruins.png", "atlases/platforms_foreground.png",
             "asset_manifest.json", "PROMPT_CURSOR.md"]
    data = {
        "version": "0.1.10",
        "package": "V0.1.6",
        "provisional": True,
        "provenance": "Suministrado por el propietario en JudgmentOfTheFallenWings_Cinematic_Coast_V0.1.6.zip",
        "license": "Recurso del propietario sin licencia declarada en el paquete. Confirmar derechos antes de publicar.",
        "sha256": {f: sha(f) for f in files},
        "panorama": {"texture": "res://" + BASE + files[0], "size": [1536, 1024], "tileable": False,
                     "horizon_y": 725, "moon": [352, 143]},
        "atlases": {},
        "pieces": {},
    }
    for key, (path, split, names) in ATLASES.items():
        data["atlases"][key] = "res://" + BASE + path
        for name, info in regions(path, split, names).items():
            info["atlas"] = key
            data["pieces"][name] = info
    for name, (key, r) in PARTS.items():
        info = {"atlas": key, "region": r, "pivot": [r[0], r[1]], "part": True}
        if name.startswith("walk") or name == "deck":
            info["surface"] = [r[0], 148 if name == "deck" else 146, r[2]]
            info["pivot"] = [r[0], info["surface"][1]]
        data["pieces"][name] = info
    with open(os.path.join(ROOT, "data/presentation/v0110_coast_assets.json"), "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write("\n")
    for k, v in data["pieces"].items():
        print(k, v)


main()
