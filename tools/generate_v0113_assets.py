#!/usr/bin/env python3
"""Recursos originales de V0.1.13: armas, Llama, Santuario, efectos y música.

No usa muestras externas. No redibuja a ALIA.
"""
from __future__ import annotations

import math
import os
import wave

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "v0113")
SR = 22050
rng = np.random.default_rng(113)


def save_wav(path: str, samples: np.ndarray, rate: int = SR) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = float(np.max(np.abs(samples))) if samples.size else 1.0
    data = np.clip(samples / max(peak, 1e-6) * 0.86, -1.0, 1.0)
    pcm = (data * 32767.0).astype("<i2")
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(rate)
        handle.writeframes(pcm.tobytes())


def env(n: int, attack: float = 0.01, power: float = 2.2) -> np.ndarray:
    t = np.linspace(0.0, 1.0, n, endpoint=False)
    a = max(int(n * attack), 1)
    rise = np.linspace(0.0, 1.0, a)
    body = (1.0 - t) ** power
    body[:a] *= rise
    return body


def tone(dur: float, freq: float, kind: str = "sine") -> np.ndarray:
    n = int(SR * dur)
    t = np.arange(n) / SR
    if kind == "noise":
        return rng.uniform(-1.0, 1.0, n)
    if kind == "square":
        return np.sign(np.sin(2 * np.pi * freq * t))
    return np.sin(2 * np.pi * freq * t)


def lowpass(x: np.ndarray, k: float) -> np.ndarray:
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += k * (v - acc)
        y[i] = acc
    return y


def write_sfx() -> None:
    folder = os.path.join(OUT, "sfx")
    specs = {
        "alia_step": (0.09, lambda n: lowpass(tone(n / SR, 0, "noise"), 0.35) * env(n, 0.01, 4.0) * 0.7),
        "alia_swing": (0.16, lambda n: lowpass(tone(n / SR, 0, "noise"), 0.22) * np.sin(np.pi * np.linspace(0, 1, n)) ** 2),
        "alia_effort": (0.18, lambda n: (tone(n / SR, 420) * 0.35 + tone(n / SR, 630) * 0.15) * env(n, 0.02, 2.4)),
        "alia_hurt": (0.22, lambda n: (tone(n / SR, 280) + tone(n / SR, 190) * 0.6) * env(n, 0.01, 2.0)),
        "alia_land": (0.12, lambda n: lowpass(tone(n / SR, 0, "noise"), 0.18) * env(n, 0.005, 3.5)),
        "soldier_attack": (0.2, lambda n: (lowpass(tone(n / SR, 0, "noise"), 0.4) + tone(n / SR, 140) * 0.4) * env(n, 0.01, 2.6)),
        "soldier_hurt": (0.16, lambda n: tone(n / SR, 210) * env(n, 0.01, 3.0)),
        "guardian_attack": (0.28, lambda n: (tone(n / SR, 90) + lowpass(tone(n / SR, 0, "noise"), 0.12)) * env(n, 0.02, 2.2)),
        "guardian_hurt": (0.2, lambda n: tone(n / SR, 120) * env(n, 0.01, 2.4)),
        "devourer_attack": (0.24, lambda n: (tone(n / SR, 640) * 0.4 + tone(n / SR, 880) * 0.25 + lowpass(tone(n / SR, 0, "noise"), 0.5) * 0.4) * env(n, 0.01, 2.8)),
        "devourer_hurt": (0.18, lambda n: tone(n / SR, 520) * env(n, 0.008, 3.2)),
        "herald_attack": (0.32, lambda n: (tone(n / SR, 70) + tone(n / SR, 105) * 0.5 + lowpass(tone(n / SR, 0, "noise"), 0.08)) * env(n, 0.02, 2.0)),
        "herald_hurt": (0.26, lambda n: (tone(n / SR, 160) + tone(n / SR, 95) * 0.7) * env(n, 0.01, 2.2)),
        "soul_attack": (0.2, lambda n: tone(n / SR, 740) * env(n, 0.02, 2.5)),
        "weapon_swap": (0.12, lambda n: tone(n / SR, 880) * env(n, 0.01, 3.0)),
    }
    for name, (dur, maker) in specs.items():
        n = int(SR * dur)
        save_wav(os.path.join(folder, name + ".wav"), maker(n))


def write_music() -> None:
    folder = os.path.join(OUT, "music")
    save_wav(os.path.join(folder, "coast_apocalypse.wav"), _coast_loop())
    save_wav(os.path.join(folder, "herald_danger.wav"), _herald_loop())


def _coast_loop() -> np.ndarray:
    dur = 16.0
    n = int(SR * dur)
    t = np.arange(n) / SR
    drone = 0.22 * np.sin(2 * np.pi * 55.0 * t) + 0.12 * np.sin(2 * np.pi * 82.5 * t)
    wind = lowpass(rng.uniform(-1.0, 1.0, n), 0.02) * 0.35
    # Campanas lentas, originales, sin melodía ajena.
    bells = np.zeros(n)
    for start, freq in ((0.4, 196.0), (4.2, 174.6), (8.0, 146.8), (12.1, 130.8)):
        i0 = int(start * SR)
        length = int(2.4 * SR)
        tt = np.arange(length) / SR
        hit = np.sin(2 * np.pi * freq * tt) * np.exp(-tt * 1.4) * 0.18
        bells[i0:i0 + length] += hit[: max(0, min(length, n - i0))]
    pulse = 0.04 * np.sin(2 * np.pi * 0.25 * t)
    return drone + wind + bells + pulse


def _herald_loop() -> np.ndarray:
    dur = 12.0
    n = int(SR * dur)
    t = np.arange(n) / SR
    low = 0.28 * np.sin(2 * np.pi * 46.0 * t) + 0.16 * np.sin(2 * np.pi * 69.0 * t)
    grind = lowpass(rng.uniform(-1.0, 1.0, n), 0.05) * 0.28
    beat = (np.sin(2 * np.pi * 2.0 * t) > 0.65).astype(np.float64)
    drum = lowpass(rng.uniform(-1.0, 1.0, n), 0.25) * beat * 0.45
    sting = 0.08 * np.sin(2 * np.pi * 233.0 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.5 * t))
    return low + grind + drum + sting


def _px(img: Image.Image, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def write_weapons() -> None:
    folder = os.path.join(OUT, "weapons")
    os.makedirs(folder, exist_ok=True)
    _dagger().save(os.path.join(folder, "dagger.png"))
    _wing().save(os.path.join(folder, "wing_slash.png"))
    _chain().save(os.path.join(folder, "chain_sword.png"))
    _blade_icon().save(os.path.join(folder, "blade.png"))


def _blade_icon() -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(6, 26), (10, 22), (26, 6), (28, 8), (12, 24), (8, 28)], fill=(120, 220, 255, 255))
    d.rectangle((8, 22, 14, 26), fill=(40, 36, 48, 255))
    return img


def _dagger() -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(8, 24), (12, 20), (24, 8), (26, 10), (14, 22), (10, 26)], fill=(210, 214, 220, 255))
    d.polygon([(22, 7), (27, 6), (25, 11)], fill=(240, 244, 248, 255))
    d.rectangle((9, 22, 15, 25), fill=(92, 48, 42, 255))
    d.rectangle((7, 25, 12, 29), fill=(48, 40, 44, 255))
    return img


def _wing() -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(4, 22), (14, 8), (28, 12), (22, 18), (26, 24), (12, 26)], fill=(168, 206, 230, 255))
    d.polygon([(10, 20), (16, 12), (22, 16), (14, 22)], fill=(232, 244, 255, 255))
    d.line([(6, 24), (18, 18)], fill=(70, 90, 120, 255), width=1)
    return img


def _chain() -> Image.Image:
    img = Image.new("RGBA", (48, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((4, 20, 10, 28), fill=(56, 48, 52, 255))
    for i, x in enumerate((12, 18, 24, 30)):
        d.ellipse((x, 18 - (i % 2), x + 6, 24 - (i % 2)), outline=(180, 176, 168, 255))
    d.polygon([(34, 16), (46, 8), (44, 14), (36, 22)], fill=(196, 204, 214, 255))
    d.polygon([(40, 10), (47, 6), (45, 12)], fill=(230, 236, 242, 255))
    return img


def write_flame() -> None:
    folder = os.path.join(OUT, "vfx")
    os.makedirs(folder, exist_ok=True)
    img = Image.new("RGBA", (48, 72), (0, 0, 0, 0))
    px = img.load()
    # Núcleo, lenguas, brasas y estela. Fondo transparente.
    for y in range(72):
        for x in range(48):
            cx = 24.0
            # estela hacia abajo
            if y > 46:
                sway = math.sin(y * 0.35) * 3.0
                if abs(x - (cx + sway)) < 2.2 - (y - 46) * 0.04:
                    px[x, y] = (180, 48, 12, 230)
                continue
            # cuerpo
            width = 10.0 - abs(y - 28) * 0.12
            if y < 18:
                width = 3.0 + (18 - y) * 0.15
            if abs(x - cx) <= width and 8 <= y <= 48:
                edge = abs(x - cx) / max(width, 1.0)
                if edge > 0.72:
                    px[x, y] = (120, 22, 8, 255)
                elif edge > 0.38:
                    px[x, y] = (220, 78, 16, 255)
                else:
                    px[x, y] = (255, 214, 92, 255)
            # lenguas laterales
            if 10 <= y <= 26 and abs(x - (14 + math.sin(y) * 1.5)) < 2.0:
                px[x, y] = (230, 90, 18, 255)
            if 12 <= y <= 28 and abs(x - (34 + math.cos(y * 0.8) * 1.4)) < 2.0:
                px[x, y] = (210, 64, 14, 255)
    # núcleo claro
    for y in range(24, 36):
        for x in range(21, 28):
            if (x - 24) ** 2 + (y - 30) ** 2 < 12:
                px[x, y] = (255, 250, 230, 255)
    # brasas
    for x, y in ((10, 40), (36, 38), (18, 52), (30, 56), (24, 62), (14, 20), (33, 18)):
        px[x, y] = (255, 170, 48, 255)
        if x + 1 < 48:
            px[x + 1, y] = (255, 120, 24, 220)
    img.save(os.path.join(folder, "abyss_flame.png"))


def write_sanctuary() -> None:
    folder = os.path.join(OUT, "sanctuary")
    os.makedirs(folder, exist_ok=True)
    sky = Image.new("RGBA", (640, 360), (18, 10, 12, 255))
    d = ImageDraw.Draw(sky)
    for y in range(360):
        shade = 18 + int(y * 0.04)
        d.line([(0, y), (639, y)], fill=(shade, 8, 10, 255))
    # volcanes lejanos
    d.polygon([(40, 210), (140, 70), (240, 210)], fill=(42, 22, 24, 255))
    d.polygon([(300, 220), (430, 48), (560, 220)], fill=(36, 18, 22, 255))
    d.polygon([(400, 90), (430, 48), (458, 92)], fill=(168, 52, 28, 255))
    # grietas
    for x in range(0, 640, 28):
        d.line([(x, 250), (x + 16, 300)], fill=(120, 36, 22, 180), width=1)
    sky.save(os.path.join(folder, "backdrop.png"))

    floor = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    fd = ImageDraw.Draw(floor)
    fd.rectangle((0, 0, 63, 15), fill=(38, 32, 36, 255))
    fd.rectangle((0, 0, 63, 3), fill=(92, 78, 70, 255))
    for x in range(0, 64, 8):
        fd.line([(x, 4), (x, 15)], fill=(24, 20, 22, 255))
    floor.save(os.path.join(folder, "floor.png"))

    plat = Image.new("RGBA", (48, 12), (0, 0, 0, 0))
    pd = ImageDraw.Draw(plat)
    pd.rectangle((0, 0, 47, 11), fill=(48, 40, 42, 255))
    pd.rectangle((0, 0, 47, 2), fill=(120, 86, 62, 255))
    plat.save(os.path.join(folder, "platform.png"))

    chain = Image.new("RGBA", (8, 48), (0, 0, 0, 0))
    cd = ImageDraw.Draw(chain)
    for y in range(0, 48, 8):
        cd.ellipse((1, y, 6, y + 7), outline=(150, 142, 130, 255))
    chain.save(os.path.join(folder, "chain.png"))

    ash = Image.new("RGBA", (4, 4), (0, 0, 0, 0))
    ash.putpixel((1, 1), (210, 92, 48, 255))
    ash.putpixel((2, 2), (160, 48, 28, 220))
    ash.save(os.path.join(folder, "ash.png"))


def main() -> None:
    write_sfx()
    write_music()
    write_weapons()
    write_flame()
    # El Santuario no se genera aquí: un borrador geométrico no alcanza la nitidez de la Costa.
    print("v0113 assets written to", OUT)


if __name__ == "__main__":
    main()
