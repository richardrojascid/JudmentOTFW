#!/usr/bin/env python3
"""Limpia copias derivadas de los atlas V0.1.4 y escribe regiones reales.

Los PNG originales del paquete no se modifican.
"""

from __future__ import annotations

import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SRC_ALIA = ROOT / "assets/visual_recovery_v014/sprites/alia_atlas_provisional.png"
SRC_ENEMIES = ROOT / "assets/visual_recovery_v014/sprites/enemies_atlas_provisional.png"
OUT_DIR = ROOT / "assets/visual_recovery_v014/derived"
MANIFEST = ROOT / "data/presentation/v014_sprite_regions.json"

# Umbrales documentados. El original tiene alfa parcial en casi todos los píxeles.
# Un corte bajo dejaba halo gris; se corta el fondo y se conserva solo el núcleo de la figura.
ALIA_ALPHA_CUT = 72
ENEMY_ALPHA_CUT = 40
ALIA_CORE = 150
ENEMY_CORE = 120
OPAQUE_BOOST = 220
COMPONENT_THRESH = 32
PAD = 3
DILATE = 2


def dilate_mask(mask: np.ndarray, steps: int) -> np.ndarray:
    keep = mask.copy()
    for _ in range(steps):
        padded = np.pad(keep, 1, constant_values=False)
        nxt = keep.copy()
        nxt |= padded[1:-1, 2:]
        nxt |= padded[1:-1, :-2]
        nxt |= padded[2:, 1:-1]
        nxt |= padded[:-2, 1:-1]
        keep = nxt
    return keep


def clean_rgba(src: Path, dest: Path, alpha_cut: int, core_threshold: int) -> dict:
    image = Image.open(src).convert("RGBA")
    arr = np.array(image)
    alpha = arr[:, :, 3].astype(np.int16)
    before = {
        "alpha0": int((alpha == 0).sum()),
        "alpha255": int((alpha == 255).sum()),
        "partial": int(((alpha > 0) & (alpha < 255)).sum()),
    }
    cleaned = alpha.copy()
    cleaned[cleaned < alpha_cut] = 0
    keep = dilate_mask(cleaned >= core_threshold, DILATE)
    cleaned[~keep] = 0
    cleaned[cleaned >= OPAQUE_BOOST] = 255
    arr[:, :, 3] = cleaned.astype(np.uint8)
    dest.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(arr, mode="RGBA").save(dest)
    after_alpha = arr[:, :, 3]
    return {
        "source": str(src.relative_to(ROOT)),
        "derived": str(dest.relative_to(ROOT)),
        "alpha_cut": alpha_cut,
        "core_threshold": core_threshold,
        "dilate": DILATE,
        "opaque_boost": OPAQUE_BOOST,
        "before": before,
        "after": {
            "alpha0": int((after_alpha == 0).sum()),
            "alpha255": int((after_alpha == 255).sum()),
            "partial": int(((after_alpha > 0) & (after_alpha < 255)).sum()),
        },
        "size": [image.size[0], image.size[1]],
        "notes": "Se anula el alfa de fondo y el halo de baja opacidad. El RGB original no se redibuja. El PNG de origen no se modifica.",
    }


def connected_components(mask: np.ndarray) -> list[tuple[int, int, int, int, int]]:
    height, width = mask.shape
    visited = np.zeros_like(mask, dtype=bool)
    comps: list[tuple[int, int, int, int, int]] = []
    ys, xs = np.where(mask)
    for y0, x0 in zip(ys.tolist(), xs.tolist()):
        if visited[y0, x0]:
            continue
        stack = [(y0, x0)]
        visited[y0, x0] = True
        minx = maxx = x0
        miny = maxy = y0
        count = 0
        while stack:
            y, x = stack.pop()
            count += 1
            minx = min(minx, x)
            maxx = max(maxx, x)
            miny = min(miny, y)
            maxy = max(maxy, y)
            for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= ny < height and 0 <= nx < width and mask[ny, nx] and not visited[ny, nx]:
                    visited[ny, nx] = True
                    stack.append((ny, nx))
        comps.append((count, minx, miny, maxx, maxy))
    comps.sort(key=lambda item: (item[2], item[1]))
    return comps


def pose_metrics(alpha: np.ndarray, box: tuple[int, int, int, int], thresh: int) -> dict:
    x0, y0, x1, y1 = box
    sub = alpha[y0 : y1 + 1, x0 : x1 + 1] >= thresh
    ys, xs = np.where(sub)
    height = y1 - y0 + 1
    bottom = int(ys.max()) + y0
    band = ys >= (ys.max() - max(4, int(height * 0.06)))
    feet_x = float(xs[band].mean() + x0)
    mid_y0 = y0 + int(height * 0.35)
    mid_y1 = y0 + int(height * 0.62)
    mids = alpha[mid_y0 : mid_y1 + 1, x0 : x1 + 1] >= thresh
    mys, mxs = np.where(mids)
    torso_x = float(mxs.mean() + x0) if mxs.size else (x0 + x1) / 2.0
    return {
        "feet_x": round(feet_x, 2),
        "torso_x": round(torso_x, 2),
        "bottom": bottom,
        "opaque": int(sub.sum()),
    }


def padded_region(box: tuple[int, int, int, int], width: int, height: int) -> list[int]:
    x0, y0, x1, y1 = box
    rx = max(0, x0 - PAD)
    ry = max(0, y0 - PAD)
    rr = min(width - 1, x1 + PAD)
    rb = min(height - 1, y1 + PAD)
    return [rx, ry, rr - rx + 1, rb - ry + 1]


def name_alia_poses(comps: list[tuple[int, int, int, int, int]]) -> list[tuple[str, tuple[int, int, int, int, int]]]:
    big = [c for c in comps if c[0] >= 80]
    if len(big) != 16:
        raise SystemExit(f"Se esperaban 16 poses de ALIA, hay {len(big)}")
    rows: list[list[tuple[int, int, int, int, int]]] = [[], [], [], []]
    # Agrupa por franja vertical real, no por cuadrícula ciega.
    centers = sorted(((c[2] + c[4]) / 2.0, c) for c in big)
    for index, (_cy, comp) in enumerate(centers):
        rows[min(3, index // 4)].append(comp)
    names = [
        ["idle_0", "idle_1", "idle_2", "idle_3"],
        ["run_0", "run_1", "run_2", "run_3"],
        ["jump", "double_jump", "fall", "land"],
        ["attack_1", "attack_2", "attack_heavy", "attack_3"],
    ]
    named: list[tuple[str, tuple[int, int, int, int, int]]] = []
    for row_i, row in enumerate(rows):
        row.sort(key=lambda item: item[1])
        if len(row) != 4:
            raise SystemExit(f"Fila {row_i} de ALIA no tiene 4 poses: {len(row)}")
        for col_i, comp in enumerate(row):
            named.append((names[row_i][col_i], comp))
    return named


def name_enemy_poses(comps: list[tuple[int, int, int, int, int]]) -> dict[str, tuple[int, int, int, int, int]]:
    big = [c for c in comps if c[0] >= 80]
    if len(big) != 4:
        raise SystemExit(f"Se esperaban 4 enemigos, hay {len(big)}")
    named: dict[str, tuple[int, int, int, int, int]] = {}
    for comp in big:
        _count, minx, miny, maxx, maxy = comp
        cx = (minx + maxx) / 2.0
        cy = (miny + maxy) / 2.0
        if cy < 580 and cx < 620:
            named["condemned_soldier"] = comp
        elif cy < 580 and cx >= 620:
            named["winged_devourer"] = comp
        elif cy >= 580 and cx < 680:
            named["ruin_guardian"] = comp
        else:
            named["wandering_soul"] = comp
    if len(named) != 4:
        raise SystemExit(f"No se pudieron nombrar los cuatro enemigos: {list(named)}")
    return named


def region_overlap(a: list[int], b: list[int]) -> bool:
    ax, ay, aw, ah = a
    bx, by, bw, bh = b
    return not (ax + aw <= bx or bx + bw <= ax or ay + ah <= by or by + bh <= ay)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    alia_clean = OUT_DIR / "alia_atlas_clean.png"
    enemies_clean = OUT_DIR / "enemies_atlas_clean.png"
    alia_stats = clean_rgba(SRC_ALIA, alia_clean, ALIA_ALPHA_CUT, ALIA_CORE)
    enemy_stats = clean_rgba(SRC_ENEMIES, enemies_clean, ENEMY_ALPHA_CUT, ENEMY_CORE)

    alia_img = Image.open(alia_clean).convert("RGBA")
    enemy_img = Image.open(enemies_clean).convert("RGBA")
    alia_alpha = np.array(alia_img)[:, :, 3]
    enemy_alpha = np.array(enemy_img)[:, :, 3]
    alia_comps = connected_components(alia_alpha >= COMPONENT_THRESH)
    enemy_comps = connected_components(enemy_alpha >= COMPONENT_THRESH)
    alia_named = name_alia_poses(alia_comps)
    enemy_named = name_enemy_poses(enemy_comps)

    discarded_alia = [
        {"area": c[0], "bbox": [c[1], c[2], c[3], c[4]]}
        for c in alia_comps
        if c[0] < 80
    ]
    discarded_enemies = [
        {"area": c[0], "bbox": [c[1], c[2], c[3], c[4]]}
        for c in enemy_comps
        if c[0] < 80
    ]

    poses: dict[str, dict] = {}
    regions: list[list[int]] = []
    for name, comp in alia_named:
        box = (comp[1], comp[2], comp[3], comp[4])
        region = padded_region(box, alia_img.size[0], alia_img.size[1])
        metrics = pose_metrics(alia_alpha, box, COMPONENT_THRESH)
        poses[name] = {
            "region": region,
            "content_bbox": [box[0], box[1], box[2] - box[0] + 1, box[3] - box[1] + 1],
            "pivot": [metrics["torso_x"], float(metrics["bottom"])],
            "feet_x": metrics["feet_x"],
            "opaque": metrics["opaque"],
            "used": True,
        }
        regions.append(region)
    for i, region in enumerate(regions):
        for other in regions[i + 1 :]:
            if region_overlap(region, other):
                raise SystemExit(f"Regiones de ALIA solapadas: {region} vs {other}")

    enemies: dict[str, dict] = {}
    enemy_regions: list[list[int]] = []
    target_height = {
        "condemned_soldier": 50,
        "winged_devourer": 46,
        "ruin_guardian": 62,
        "wandering_soul": 52,
    }
    flying = {"winged_devourer", "wandering_soul"}
    for enemy_id, comp in enemy_named.items():
        box = (comp[1], comp[2], comp[3], comp[4])
        region = padded_region(box, enemy_img.size[0], enemy_img.size[1])
        metrics = pose_metrics(enemy_alpha, box, COMPONENT_THRESH)
        enemies[enemy_id] = {
            "region": region,
            "content_bbox": [box[0], box[1], box[2] - box[0] + 1, box[3] - box[1] + 1],
            "pivot": [metrics["torso_x"], float(metrics["bottom"])],
            "target_height": target_height[enemy_id],
            "flying": enemy_id in flying,
            "opaque": metrics["opaque"],
            "used": True,
            "animated_sheet": False,
        }
        enemy_regions.append(region)
    for i, region in enumerate(enemy_regions):
        for other in enemy_regions[i + 1 :]:
            if region_overlap(region, other):
                raise SystemExit(f"Regiones de enemigos solapadas: {region} vs {other}")

    idle_height = poses["idle_0"]["content_bbox"][3]
    manifest = {
        "version": "0.1.4",
        "provisional": True,
        "note": "Atlas generados provisionales. No son animación final. Originales intactos; el juego usa copias derivadas limpias.",
        "filter": "nearest",
        "logical_resolution": [640, 360],
        "alia": {
            "source_atlas": "res://assets/visual_recovery_v014/sprites/alia_atlas_provisional.png",
            "atlas": "res://assets/visual_recovery_v014/derived/alia_atlas_clean.png",
            "target_idle_height": 64,
            "scale": round(64.0 / float(idle_height), 5),
            "poses": poses,
            "states": {
                "idle": ["idle_0", "idle_1", "idle_2", "idle_3"],
                "idle_alt": ["idle_1", "idle_2", "idle_3", "idle_0"],
                "walk": ["run_0", "run_1", "run_2", "run_3"],
                "run": ["run_0", "run_1", "run_2", "run_3"],
                "jump": ["jump"],
                "double_jump": ["double_jump"],
                "fall": ["fall"],
                "land": ["land"],
                "dash": ["run_1", "run_2"],
                "glide": ["fall"],
                "light_1": ["attack_1"],
                "light_2": ["attack_2"],
                "light_3": ["attack_3"],
                "heavy": ["attack_heavy"],
                "air": ["attack_2"],
                "down": ["attack_heavy"],
                "block": ["idle_0"],
                "parry": ["idle_1"],
                "counter": ["attack_3"],
                "hurt": ["idle_3"],
                "death": ["land"],
                "execute": ["attack_heavy"],
                "transform": ["idle_2"],
                "wings": ["idle_0"],
            },
        },
        "enemies": {
            "source_atlas": "res://assets/visual_recovery_v014/sprites/enemies_atlas_provisional.png",
            "atlas": "res://assets/visual_recovery_v014/derived/enemies_atlas_clean.png",
            "poses": enemies,
        },
        "cleanup": {"alia": alia_stats, "enemies": enemy_stats},
        "discarded": {
            "alia_speckles": discarded_alia,
            "enemy_speckles": discarded_enemies,
            "unused_poses": [],
            "notes": [
                "No se cortó en cuadrícula ciega: las regiones salen de componentes conexos con alfa >= 32.",
                "Las motas pequeñas desconectadas no se usan.",
                "Las referencias de ALIA no se usan como sprites de gameplay.",
            ],
        },
        "pending_placeholders": [
            "abyss_herald",
            "training_dummy",
            "bestiary_portraits_v013",
            "magic_bolt",
            "soul_pickup",
            "relic_pickup",
        ],
    }
    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps({"alia_poses": list(poses), "enemies": list(enemies), "scale": manifest["alia"]["scale"]}, indent=2))
    print("cleanup alia", alia_stats["before"], "->", alia_stats["after"])
    print("cleanup enemies", enemy_stats["before"], "->", enemy_stats["after"])


if __name__ == "__main__":
    main()
