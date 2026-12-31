#!/usr/bin/env python3
"""Erfundene Karten fuer Planeten anderer Sterne: Von ihren Oberflaechen gibt es keine Fotos.
Aufruf: fremdwelten_erzeugen.py ZIELORDNER"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

H = 512
v, u = np.meshgrid((np.arange(H) + .5) / H, (np.arange(2 * H) + .5) / (2 * H), indexing="ij")
la, lo = (.5 - v) * np.pi, (u - .5) * 2 * np.pi
KUGEL = np.stack([np.cos(la) * np.sin(lo), np.sin(la), np.cos(la) * np.cos(lo)])


def rauschen(keim, fein, stufen=7, abfall=.55, ort=None):
    """Rauschen auf der Kugel, ohne Naht und ohne Pole. Ergebnis 0 bis 1."""
    g = np.random.default_rng(keim).random((32, 32, 32)).astype(np.float32)
    p = KUGEL if ort is None else ort
    s, k = 0, 1.
    for i in range(stufen):
        s = s + k * nd.map_coordinates(g, p * fein * 2 ** i + 7.3 * i + 40, order=3 if i < 3 else 1, mode="grid-wrap")
        k *= abfall
    a, b = s.min(), s.max()
    s = (s - a) / (b - a)
    return np.clip(.5 + .5 * np.tanh((s - np.median(s)) * 3.2) / np.tanh(1.6), 0, 1)


def weich(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def farben(x, stufen):
    w = [s[0] for s in stufen]
    return np.stack([np.interp(x, w, [s[1][i] / 255 for s in stufen]) for i in range(3)], 2)


def relief(h, kraft):
    """Leichte Schattierung, damit Berge zu erkennen sind."""
    dx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
    dy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    return np.clip(1 + kraft * (dx * .7 + dy * .7), .55, 1.5)[..., None]


def krater(h, keim, zahl):
    r = np.random.default_rng(keim)
    h = h.copy()
    for _ in range(zahl):
        m = r.normal(size=3)
        m /= np.linalg.norm(m)
        gr = .012 + .10 * r.random() ** 5
        d = np.arccos(np.clip(np.tensordot(m, KUGEL, 1), -1, 1)) / gr
        h += (-.16 * weich(1, .55, d) + .13 * np.exp(-((d - 1) / .16) ** 2)) * min(1, gr * 26)
    return h


def speichern(n, b):
    Image.fromarray((np.clip(b, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{sys.argv[1]}/{n}.jpg", quality=90)


def wolken(b, keim, menge):
    n = rauschen(keim, 2.2, 8, .6, KUGEL * np.array([1, 2.0, 1])[:, None, None] + .16 * (rauschen(keim + 1, 1.7, 4) - .5))
    a = (weich(1 - menge, 1.15 - menge * .4, n) * .92)[..., None]
    return b * (1 - a) + a * np.array([.93, .94, .96])


# Meer mit Inseln
h = rauschen(11, 1.5, 8, .56)
land = weich(.60, .615, h)[..., None]
meer = farben(h, [(0, (8, 26, 62)), (.45, (14, 54, 96)), (.60, (38, 108, 128))])
fest = farben(h + .25 * (rauschen(12, 4) - .5), [(.55, (150, 136, 96)), (.70, (92, 98, 66)), (.85, (112, 94, 78)), (1, (190, 186, 182))]) * relief(h, 9)
b = meer * (1 - land) + fest * land
eis = weich(1.26, 1.36, np.abs(la) + .2 * (h - .5))[..., None]
speichern("fremd_meer", wolken(b * (1 - eis) + eis * .92, 13, .46))

# Wueste
h = rauschen(21, 1.8, 8, .6)
h = krater(h, 22, 60)
b = farben(h, [(0, (74, 42, 32)), (.35, (142, 84, 54)), (.65, (186, 122, 78)), (1, (222, 176, 128))]) * relief(h, 7)
speichern("fremd_wueste", b)

# Glutwelt: dunkle Kruste mit leuchtenden Rissen
h = rauschen(31, 1.6, 7)
r = 1 - np.abs(rauschen(32, 3.0, 6, .5) - .5) * 2
r = r ** 14 * weich(.25, .75, rauschen(33, 1.2, 4))
b = farben(h, [(0, (26, 20, 20)), (.5, (58, 44, 40)), (1, (96, 76, 66))]) * relief(h, 8)
speichern("fremd_glut", b + r[..., None] * np.array([1.0, .38, .08]) * 1.5)

# Eiswelt: helle Flaechen, blaue Risse
h = rauschen(41, 1.7, 8, .55)
r = 1 - np.abs(rauschen(42, 2.2, 5, .45) - .5) * 2
b = farben(h, [(0, (150, 176, 198)), (.5, (206, 220, 230)), (1, (244, 248, 250))]) * relief(h, 5)
b = b * (1 - .55 * (r ** 22)[..., None] * np.array([1.0, .62, .35]))
speichern("fremd_eis", b)

# Fels mit Kratern
h = krater(rauschen(51, 2.0, 8, .58) * .8, 52, 420)
b = farben(h, [(0, (64, 58, 54)), (.4, (106, 98, 90)), (.8, (150, 140, 128)), (1.1, (190, 180, 168))]) * relief(h, 9)
speichern("fremd_fels", b)

# Gasriese: Baender mit Wirbeln, neutral hell, die Farbe kommt im Spiel dazu
stoer = rauschen(61, 3.0, 7, .6, KUGEL * np.array([1, 3.2, 1])[:, None, None])
br = la + .10 * (stoer - .5) + .03 * (rauschen(62, 9, 4) - .5)
band = np.random.default_rng(63).random(64)
s = nd.gaussian_filter1d(np.interp(np.linspace(0, 63, 1024), np.arange(64), band), 7)
s = (s - s.min()) / (s.max() - s.min())
b = farben(np.interp(br, np.linspace(-1.75, 1.75, 1024), s) + .18 * (stoer - .5), [(0, (128, 104, 88)), (.4, (186, 160, 136)), (.7, (222, 204, 182)), (1, (244, 236, 222))])
speichern("fremd_gas", b)

# Sternoberflaeche, kachelbar: R = Koerner (heisse Zellen mit dunklen Raendern), G = grosse Flecken
N = 512
from scipy.spatial import cKDTree
r = np.random.default_rng(71)
p = r.random((1600, 2)) * N
alle = np.concatenate([p + [i * N, j * N] for i in (-1, 0, 1) for j in (-1, 0, 1)])
y, x = np.mgrid[0:N, 0:N]
verzerrt = [nd.gaussian_filter(r.standard_normal((N, N)), 5, mode="wrap") * 28 for _ in range(2)]
d, _ = cKDTree(alle).query(np.stack([y + verzerrt[0], x + verzerrt[1]], -1).reshape(-1, 2), k=2)
zellen = weich(0, 9, (d[:, 1] - d[:, 0]).reshape(N, N)) * (.8 + .2 * weich(14, 0, d[:, 0].reshape(N, N)))
f = sum(nd.gaussian_filter(r.standard_normal((N, N)), s, mode="wrap") * s for s in (6, 12, 24, 40))
f = .5 + .5 * np.tanh(f / f.std())
Image.fromarray((np.stack([nd.gaussian_filter(zellen, 1.8, mode="wrap"), f, f], 2) * 255).astype(np.uint8)).save(f"{sys.argv[1]}/sternkorn.jpg", quality=90)
