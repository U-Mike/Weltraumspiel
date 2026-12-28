#!/usr/bin/env python3
"""Kachelbare Feinstruktur: R = Schiffsplatten, G = Gestein, B = Rauschen.  Aufruf: oberflaeche_erzeugen.py grafik/oberflaeche.png"""
import sys
import numpy as np
from PIL import Image
N = 512; r = np.random.default_rng(5)
def weich(x, s):
    f = np.fft.fftfreq(N) * N; g = np.exp(-(f[:, None] ** 2 + f[None] ** 2) / (2 * (N / (2 * np.pi * s)) ** 2)); return np.real(np.fft.ifft2(np.fft.fft2(x) * g))
def norm(x): return (x - x.mean()) / x.std()
p = np.full((N, N), .86)
def teile(x, y, w, h, t):
    if t > 0 and max(w, h) > 40 and (t > 3 or r.random() < .8):
        if w > h: c = int(w * r.choice([.33, .5, .66])); teile(x, y, c, h, t - 1); teile(x + c, y, w - c, h, t - 1)
        else: c = int(h * r.choice([.33, .5, .66])); teile(x, y, w, c, t - 1); teile(x, y + c, w, h - c, t - 1)
        return
    p[y:y + h, x:x + w] *= r.uniform(.86, 1.12); p[y:y + 2, x:x + w] *= .55; p[y:y + h, x:x + 2] *= .55; p[y + 2:y + 3, x + 2:x + w] *= 1.12
    if min(w, h) > 24 and r.random() < .3: p[y + h // 2 - 3:y + h // 2 + 3, x + 8:x + w - 8:6] *= .7
teile(0, 0, N, N, 7)
p *= 1 + .03 * norm(weich(r.standard_normal((N, N)), 6)) + .02 * r.standard_normal((N, N))
g = .5 + .11 * norm(weich(r.standard_normal((N, N)), 14)) + .09 * norm(weich(r.standard_normal((N, N)), 4)) + .06 * norm(weich(r.standard_normal((N, N)), 1.3))
yy, xx = np.mgrid[:N, :N]
for _ in range(90):
    cx, cy, ra = r.uniform(0, N), r.uniform(0, N), r.uniform(4, 26) * r.uniform(.4, 1)
    d = np.hypot((xx - cx + N / 2) % N - N / 2, (yy - cy + N / 2) % N - N / 2) / ra; dy = ((yy - cy + N / 2) % N - N / 2) / ra
    g += np.where(d < 1, -.10 + .16 * dy * d, 0) + .10 * np.exp(-((d - 1.05) * 5) ** 2)
b = .5 + .18 * norm(weich(r.standard_normal((N, N)), 3))
Image.fromarray((np.clip(np.stack([p, g, b], 2), 0, 1) * 255).astype(np.uint8)).save(sys.argv[1])
