#!/usr/bin/env python3
"""Erzeugt die Bilder fuer den Saturn aus Aufnahmen der NASA-Sonde Cassini (Adressen in CREDITS.md).

saturn.jpg       Karte der Wolkenbaender, ohne Licht, weil sich der Saturn dreht
saturnlicht.jpg  Tag, Nacht und der Schatten der Ringe. Das bleibt stehen, waehrend sich die Wolken darunter drehen.
saturnringe.png  Farbe und Dichte der Ringe von innen nach aussen
enceladus.jpg    Karte des Monds
Die Zahlen unten muessen zu skripte/flug/himmel.gd passen.
Aufruf: saturn_backen.py ORDNER ZIELORDNER   (portrait.jpg, ringe.jpg, encg.jpg)
Fehlt ringe.jpg oder encg.jpg, bleibt das fertige Bild im ZIELORDNER, wie es ist.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

Image.MAX_IMAGE_PIXELS = None
SONNE = np.array([0.85, 0.42, 0.02])
FLACH = 0.902  # Saturn ist an den Polen sichtbar abgeplattet
RING_INNEN, RING_AUSSEN = 1.20, 2.35  # in Saturnradien
q, z = sys.argv[1], sys.argv[2]
sonne = SONNE / np.linalg.norm(SONNE)


def bild(n):
    return np.asarray(Image.open(f"{q}/{n}").convert("RGB")).astype(np.float32) / 255


def srgb(f):
    f = np.clip(f, 0, 1)
    return (np.where(f <= 0.0031308, f * 12.92, 1.055 * f ** (1 / 2.4) - 0.055) * 255 + 0.5).astype(np.uint8)


# --- Ringe: Bildspalte -> Abstand in km, geeicht an bekannten Kanten und Luecken
if os.path.exists(f"{q}/ringe.jpg"):
    r = bild("ringe.jpg")[340:380].mean(0) ** 2.2
    km = np.interp(np.arange(len(r)), [560, 4040, 4265, 5293, 5533, 5817], [74490, 117580, 122170, 133589, 136775, 140180],
                   left=0, right=1e9)
    wo = np.linspace(RING_INNEN, RING_AUSSEN, 2048) * 60268
    farbe = np.stack([np.interp(wo, km, nd.uniform_filter1d(r[:, k], 3)) for k in range(3)], 1)
    hell = farbe.mean(1)
    dichte = np.clip(np.interp(hell, [0, 0.02, 0.06, 0.20, 0.45], [0, 0.10, 0.34, 0.80, 0.97]), 0, 1)
    rand = np.clip((wo - 74490) / 900, 0, 1) * np.clip((140600 - wo) / 200, 0, 1)
    dichte *= rand
    ton = farbe / np.maximum(dichte, 0.05)[:, None]
    ton = ton / np.percentile(ton[dichte > 0.7], 98) * 0.95
    aus = np.concatenate([srgb(ton), (dichte * 255).astype(np.uint8)[:, None]], 1)
    Image.fromarray(np.repeat(aus[None], 4, 0), "RGBA").save(f"{z}/saturnringe.png")
else:
    dichte = np.asarray(Image.open(f"{z}/saturnringe.png"))[0, :, 3] / 255.0

# --- Farbbaender: aus dem grossen Cassini-Portraet auf die Kugel zurueckgerechnet
p = bild("portrait.jpg") ** 2.2
R, mx, my, nk = 1584.0, 4397.0, 2203.0, np.radians(-14.5)
lat = np.radians(np.arange(-88, 4.01, 0.1))
summe = np.zeros((len(lat), 3))
for la in np.radians(np.arange(12, 46, 2.0)):
    x, y, t = np.cos(lat) * np.sin(la), FLACH * np.sin(lat), np.cos(lat) * np.cos(la)
    sx, sy = mx + R * x, my - R * (y * np.cos(nk) - t * np.sin(nk))
    summe += np.stack([nd.map_coordinates(p[..., k], [sy, sx], order=1) for k in range(3)], 1)
band = summe / summe.max()
lum = band.mean(1, keepdims=True)
glatt = nd.gaussian_filter1d(lum, 160, axis=0)
band = band / np.maximum(glatt, 0.02) * 0.62
fein = band - nd.gaussian_filter1d(band, 25, axis=0)
mittel = band.mean(0)
band = np.clip(nd.gaussian_filter1d(band, 25, axis=0) + fein * 3.2, 0, 1)

H, W = 1024, 2048
v, u = np.meshgrid((np.arange(H) + 0.5) / H, (np.arange(W) + 0.5) / W, indexing="ij")
breite = (0.5 - v) * np.pi
rng = np.random.default_rng(4)
F = np.fft.fft2(rng.standard_normal((H, W)))
fy, fx = np.fft.fftfreq(H)[:, None] * H, np.fft.fftfreq(W)[None] * W
def wirbel(a, b, k):  # langgezogene Schlieren
    g = np.fft.ifft2(F * np.exp(-(np.abs(fx) / a) ** 1.2 - (np.abs(fy) / b) ** 1.4) * (np.hypot(fx, fy) > k)).real
    return g / g.std()
band = np.clip(mittel + (band - mittel) * 1.3, 0, 1)
grau = band.mean(1, keepdims=True)
band = np.clip(grau + (band - grau) * 0.95, 0, 1)
s1, s2 = wirbel(9, 60, 3), wirbel(40, 160, 12)
versatz = s1 * 0.010 + s2 * 0.0035 * np.cos(breite)
sicht = -np.abs(breite + versatz * 1.6 + 0.02)  # Norden aus dem Sueden gespiegelt, dort liegt im Portraet der Ring davor
karte = np.stack([np.interp(sicht, lat, band[:, k]) for k in range(3)], 2)
karte *= (1 + 0.014 * s2 * (0.4 + np.cos(breite)) + 0.016 * s1)[..., None]
pol = np.clip((np.abs(breite) - 1.15) / 0.4, 0, 1)[..., None]
karte = karte * (1 - 0.35 * pol) + np.array([0.20, 0.22, 0.24]) * 0.35 * pol

# --- Licht, Ringschatten, dunkler Rand
a = u * 2 * np.pi
n = np.stack([np.sin(a) * np.cos(breite), np.sin(breite), np.cos(a) * np.cos(breite)], 2)
ort = n * np.array([1, FLACH, 1])
nn = n / np.array([1, FLACH, 1])
nn /= np.linalg.norm(nn, axis=2, keepdims=True)
s = nn @ sonne
t = -ort[..., 1] / sonne[1]  # Weg zur Sonne bis zur Ringebene
tr = np.hypot(ort[..., 0] + sonne[0] * t, ort[..., 2] + sonne[2] * t)
d = np.interp(tr, np.linspace(RING_INNEN, RING_AUSSEN, 2048), nd.gaussian_filter1d(dichte, 2.5), left=0, right=0)
schatten = 1 - 0.93 * np.where(t > 0, d, 0)
tag = np.clip(s * 1.08 + 0.05, 0, 1) ** 0.85
Image.fromarray(srgb(karte)).save(f"{z}/saturn.jpg", quality=90)
Image.fromarray(srgb(tag * schatten)).save(f"{z}/saturnlicht.jpg", quality=92)

# --- Enceladus
if os.path.exists(f"{q}/encg.jpg"):
    e = np.asarray(Image.open(f"{q}/encg.jpg").convert("L").resize((2048, 1024), Image.LANCZOS)).astype(np.float32) / 255
    e = np.clip(0.80 + (e - np.median(e)) * 1.5, 0.05, 1)
    Image.fromarray((np.stack([e * 0.95, e * 0.985, e], 2) * 255).astype(np.uint8)).resize((1024, 512), Image.LANCZOS).save(f"{z}/enceladus.jpg", quality=90)
