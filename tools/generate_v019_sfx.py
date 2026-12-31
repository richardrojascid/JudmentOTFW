"""Efectos de sonido PROVISIONALES sintetizados para V0.1.9. Sin voz ni muestras externas."""
import os, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "provisional", "v019_sfx")
rng = np.random.default_rng(19)


def t(d):
    return np.arange(int(SR * d)) / SR


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def low(x, k):
    y = np.zeros_like(x)
    acc = 0.0
    ks = np.broadcast_to(k, x.shape)
    for i, v in enumerate(x):
        acc += ks[i] * (v - acc)
        y[i] = acc
    return y


def sweep(d, f0, f1):
    f = np.geomspace(f0, f1, int(SR * d))
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def env(d, a=0.005, p=3.0):
    x = t(d)
    return np.minimum(x / a, 1.0) * (1 - x / d) ** p


def save(name, x, gain=0.8):
    x = x / max(np.abs(x).max(), 1e-6) * gain
    fade = min(200, len(x))
    x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


os.makedirs(OUT, exist_ok=True)
d = 0.16
save("hit_light", (low(noise(d), 0.5) * 0.8 + sweep(d, 260, 90)) * env(d, 0.002, 4), 0.7)
d = 0.4
save("hit_heavy", (low(noise(d), 0.25) * 1.5 + sweep(d, 150, 40) * 1.2) * env(d, 0.003, 3), 0.9)
d = 0.3
save("hurt", (sweep(d, 320, 110) + low(noise(d), 0.3) * 1.4) * env(d, 0.004, 2.5), 0.8)
d = 0.45
save("knockdown", (sweep(d, 110, 35) * 1.5 + low(noise(d), 0.12) * 3) * env(d, 0.005, 3), 0.9)
d = 0.3
x = t(d)
save("block", sum(np.sin(2 * np.pi * f * x) for f in (820, 1230, 1870)) * env(d, 0.002, 4), 0.5)
d = 0.6
x = t(d)
save("parry", sum(np.sin(2 * np.pi * f * x) * g for f, g in ((1320, 1), (1980, .7), (2790, .4))) * env(d, 0.002, 3), 0.55)
d = 0.18
save("evade", low(noise(d), np.linspace(0.1, 0.5, int(SR * d))) * np.sin(np.pi * t(d) / d), 0.35)
d = 0.6
save("kill", (sweep(d, 500, 60) * 0.6 + low(noise(d), np.linspace(0.4, 0.03, int(SR * d))) * 2) * env(d, 0.01, 2), 0.7)
d = 0.22
save("swing", low(noise(d), np.linspace(0.08, 0.35, int(SR * d))) * np.sin(np.pi * t(d) / d) ** 2, 0.4)
d = 1.0
x = t(d)
save("fire_charge", (low(noise(d), np.linspace(0.03, 0.3, len(x))) * 2 + sweep(d, 70, 180) * 0.5) * (x / d) ** 1.5, 0.7)
d = 1.0
x = t(d)
save("fire_breath", (low(noise(d), 0.18) * (1 + 0.4 * np.sin(2 * np.pi * 13 * x)) + low(noise(d), 0.04) * 2) * np.minimum(x / 0.06, 1) * np.minimum((d - x) / 0.3, 1), 0.85)
d = 1.6
x = t(d)
pulses = 0.5 + 0.5 * np.sin(2 * np.pi * (3 + 4 * x / d) * x)
save("tentacle_warn", (sweep(d, 55, 110) + low(noise(d), 0.06) * 3) * pulses * np.minimum(x / 0.2, 1) * (0.5 + 0.5 * x / d), 0.7)
d = 0.5
save("tentacle_burst", (low(noise(d), np.linspace(0.6, 0.05, int(SR * d))) * 2 + sweep(d, 180, 45)) * env(d, 0.004, 2.5), 0.85)
d = 1.4
x = t(d)
save("boss_entrance", (sweep(d, 90, 38) + sweep(d, 135, 57) * 0.5 + low(noise(d), 0.05) * 3) * env(d, 0.15, 1.5), 0.85)
d = 0.6
save("boss_slam", (sweep(d, 120, 30) * 1.5 + low(noise(d), 0.15) * 2.5) * env(d, 0.004, 2.5), 0.9)
