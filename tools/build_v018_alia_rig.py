#!/usr/bin/env python3
"""Anota por pose la región del pecho, las dos manos y los apoyos de ALIA (V0.1.8).

No crea ni modifica ningún PNG. Uso desde la raíz del repo:
    python3 tools/build_v018_alia_rig.py

Salida: assets/characters/alia/derived_v018/rig_v018.json, en texels del recorte de cada pose.
  chest       [cx, cy, rx, ry] elipse exterior de la región del pecho.
  chest_gain  fracción del recorrido que admite la pose (menor si un brazo la tapa).
  grip        hombro, puño, guarda y punta de la mano que sostiene la espada.
  free        hombro y mano del brazo libre.
  free_seen   False si ese brazo queda oculto y el punto es una estimación.
  foot        punto de apoyo del pie en las poses del ciclo de carrera.
"""
import json
import os

RIG = "assets/characters/alia/derived_v017/rig.json"
OUT = "assets/characters/alia/derived_v018/"

# pose base: (pecho, ganancia, grip o None, brazo libre, visible)
BASE = {
    "idle_0": ((140, 92, 22, 24), 1.0, None, ((134, 84), (150, 146)), False),
    "idle_1": ((139, 92, 22, 24), 1.0, ((116, 90), (100, 148), (106, 162), (156, 262)), ((134, 84), (150, 146)), False),
    "idle_2": ((152, 92, 22, 24), 1.0, ((128, 90), (113, 148), (119, 162), (170, 262)), ((146, 84), (162, 146)), False),
    "idle_3": ((152, 92, 22, 24), 1.0, ((128, 90), (111, 148), (117, 162), (172, 262)), ((146, 84), (162, 146)), False),
    "run_0": ((177, 108, 22, 22), 1.0, ((152, 98), (100, 128), (86, 136), (10, 176)), ((172, 100), (204, 132)), True),
    "run_1": ((182, 112, 21, 21), 0.9, None, ((176, 104), (224, 106)), True),
    "run_2": ((182, 114, 21, 21), 0.9, ((150, 106), (108, 126), (94, 132), (12, 164)), ((180, 106), (228, 112)), True),
    "run_3": ((185, 122, 21, 21), 0.9, ((160, 116), (104, 140), (90, 147), (8, 180)), ((182, 114), (210, 156)), True),
    "jump": ((160, 99, 21, 21), 1.0, ((138, 90), (96, 128), (82, 136), (8, 184)), ((156, 92), (160, 128)), False),
    "double_jump": ((183, 81, 21, 21), 1.0, ((158, 74), (110, 106), (96, 114), (22, 164)), ((178, 74), (182, 110)), False),
    "fall": ((182, 95, 21, 21), 1.0, ((160, 88), (110, 114), (98, 120), (20, 160)), ((178, 88), (184, 124)), False),
    "land": ((176, 112, 21, 21), 0.9, None, ((172, 104), (180, 138)), False),
    "attack_1": ((141, 131, 21, 21), 0.8, None, ((150, 128), (222, 150)), True),
    "attack_2": ((147, 123, 18, 18), 0.6, ((163, 117), (212, 134), (232, 140), (300, 150)), ((140, 116), (128, 150)), False),
    "attack_heavy": ((160, 136, 18, 17), 0.6, ((180, 138), (211, 169), (226, 184), (290, 224)), ((150, 130), (140, 160)), False),
    "attack_3": ((143, 114, 18, 21), 0.7, ((128, 100), (139, 160), (148, 170), (226, 226)), ((146, 104), (146, 150)), False),
}

# Apoyo del pie en cada pose del ciclo.
FEET = {"run_0": (196, 258), "run_1": (72, 259), "run_2": (43, 250), "run_3": (220, 261)}


def main():
    rig = json.load(open(RIG))["poses"]
    out = {"provisional": True, "chest_core": 0.4, "poses": {}}
    for name, info in rig.items():
        base = info["base"]
        chest, gain, grip, free, seen = BASE[base]
        grip = info.get("grip") or grip
        entry = {
            "chest": list(chest),
            "chest_gain": gain,
            "grip": [list(p) for p in grip],
            "free": [list(p) for p in free],
            "free_seen": seen,
        }
        if base in FEET:
            entry["foot"] = list(FEET[base])
        out["poses"][name] = entry
    os.makedirs(OUT, exist_ok=True)
    with open(OUT + "rig_v018.json", "w") as f:
        json.dump(out, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
