#!/usr/bin/env python3
"""Erzeugt die Platzhalter-Grafiken der Diagnose-App rein rechnerisch.

In Phase 2 ersetzen echte NASA-Aufnahmen die Planetenbilder.
Aufruf im Projektordner: python3 werkzeuge/grafik_erzeugen.py
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1024, 512
lon = (np.arange(W) + 0.5) / W * 2 * np.pi
lat = (np.arange(H) + 0.5) / H * np.pi
P = np.stack([np.sin(lat)[:, None] * np.cos(lon), np.sin(lat)[:, None] * np.sin(lon),
              np.repeat(np.cos(lat)[:, None], W, 1)], -1)


def rauschen(p, gitter):
    """Weiches 3D-Zufallsrauschen, auf der Kugel ohne Naht."""
    n = gitter.shape[0]
    q = p % n
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                g = gitter[(i[..., 0] + dx) % n, (i[..., 1] + dy) % n, (i[..., 2] + dz) % n]
                r = r + g * abs(1 - dx - f[..., 0]) * abs(1 - dy - f[..., 1]) * abs(1 - dz - f[..., 2])
    return r


def fbm(p, keim, frequenz, stufen):
    gitter = np.random.default_rng(keim).random((32, 32, 32))
    s, a, summe = 0, 1.0, 0
    for k in range(stufen):
        s = s + a * rauschen(p * frequenz * 2 ** k + 7.3 * k + 16, gitter)
        summe += a
        a *= 0.5
    return s / summe


def stufe(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mischen(a, b, t):
    return a + (b - a) * t[..., None]


def bild(rgb, datei):
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(datei, quality=90)


f = lambda *c: np.array(c, float)
hoehe = fbm(P, 3, 1.7, 7)
feucht = fbm(P, 9, 2.5, 5)
breite = np.abs(P[..., 2])
land = mischen(f(.30, .36, .16), f(.62, .50, .32), stufe(feucht + (0.35 - np.abs(breite - .35)), .55, .85))
land = mischen(land, f(.45, .40, .36), stufe(hoehe, .60, .70))
meer = mischen(f(.015, .055, .17), f(.04, .22, .34), stufe(hoehe, .42, .52))
planet = mischen(meer, land, stufe(hoehe, .518, .528))
planet = mischen(planet, f(.93, .96, 1.), stufe(breite + (hoehe - .5) * .6, .84, .90))
bild(planet, "grafik/planet.jpg")

wirbel = P + 0.35 * np.stack([fbm(P, k, 2.2, 3) for k in (21, 22, 23)], -1)
w = stufe(fbm(wirbel * f(1, 1, 2.2), 5, 2.4, 7), .50, .70)
bild(np.repeat(w[..., None], 3, -1), "grafik/wolken.jpg")

m = .42 + .5 * (fbm(P, 31, 3.0, 7) - .5)
m = m - .16 * stufe(fbm(P, 32, 1.3, 3), .50, .60)
z = np.random.default_rng(8)
for _ in range(260):
    v = z.normal(size=3)
    v /= np.linalg.norm(v)
    r = .012 + .10 * z.random() ** 5
    d = np.arccos(np.clip(P @ v, -1, 1)) / r
    m = m + .10 * np.exp(-((d - 1) / .16) ** 2) - .07 * (1 - stufe(d, .75, .95))
bild(m[..., None] * f(1, .98, .94), "grafik/mond.jpg")


def himmel(b, h, keim):
    a = np.linspace(0, 1, h)[:, None, None]
    n = np.repeat(f(.02, .03, .10) * (1 - a) + f(.03, .10, .22) * a, b, 1)
    im = Image.fromarray((n * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    g = np.random.default_rng(keim)
    for x, y, s in zip(g.integers(0, b, b // 3), g.integers(0, h, b // 3), g.random(b // 3) ** 4):
        c = int(90 + 165 * s)
        d.ellipse([x - s * 1.6, y - s * 1.6, x + s * 1.6, y + s * 1.6], fill=(c, c, 255 if c > 200 else c))
    return im


def kugel(im, cx, cy, r):
    """Setzt den Planeten als beleuchtete Kugel ins Bild."""
    y, x = np.mgrid[0:im.height, 0:im.width]
    dx, dy = (x - cx) / r, (y - cy) / r
    q = dx * dx + dy * dy
    dz = np.sqrt(np.clip(1 - q, 0, 1))
    u = ((np.arctan2(dx, dz) / (2 * np.pi) + .62) % 1 * (W - 1)).astype(int)
    v = (np.arccos(np.clip(-dy, -1, 1)) / np.pi * (H - 1)).astype(int)
    l = np.clip((-.6 * dx - .45 * dy + .66 * dz), 0, 1)
    farbe = mischen(planet[v, u], f(1, 1, 1), w[v, u]) * (l[..., None] * 1.1 + .02)
    farbe += f(.3, .6, 1.) * ((1 - dz) ** 3 * np.clip(l + .25, 0, 1))[..., None]
    maske = np.clip((1 - np.sqrt(q)) * r + .5, 0, 1)[..., None]
    basis = np.asarray(im).astype(float) / 255
    schein = np.exp(-np.clip(np.sqrt(q) - 1, 0, None) * 9)[..., None] * f(.12, .30, .6) * (q[..., None] > 1)
    return Image.fromarray((np.clip((basis + schein) * (1 - maske) + farbe * maske, 0, 1) * 255).astype(np.uint8))


def bahn(im, cx, cy, r, dicke):
    """Heller Ring einer Umlaufbahn mit kleinem Schiff als Punkt."""
    e = Image.new("RGBA", im.size)
    ImageDraw.Draw(e).ellipse([cx - r * 1.55, cy - r * .42, cx + r * 1.55, cy + r * .42], outline=(120, 220, 255, 255), width=dicke)
    e = e.rotate(18, center=(cx, cy), resample=Image.BICUBIC)
    a = np.asarray(e).copy()
    y, x = np.mgrid[0:im.height, 0:im.width]
    hinten = (y - cy) < -(x - cx) * np.tan(np.radians(18))
    a[..., 3] = np.where(hinten & ((x - cx) ** 2 + (y - cy) ** 2 < r * r), 0, a[..., 3])
    return Image.alpha_composite(im.convert("RGBA"), Image.fromarray(a)).convert("RGB")


gross = bahn(kugel(himmel(1024, 1024, 1), 512, 512, 270), 512, 512, 270, 14)
gross.resize((512, 512), Image.LANCZOS).save("grafik/icon.png")
gross.resize((192, 192), Image.LANCZOS).save("grafik/icon_192.png")
# Vordergrund und Hintergrund fuer runde Android-Symbole.
gross.resize((432, 432), Image.LANCZOS).save("grafik/icon_vordergrund.png")
himmel(432, 432, 2).save("grafik/icon_hintergrund.png")

# Kachel fuer den Google-TV-Startbildschirm: 320 x 180, hier in doppelter Groesse.
b = bahn(kugel(himmel(640, 360, 3), 500, 200, 105), 500, 200, 105, 6)
d = ImageDraw.Draw(b)
schrift = ImageFont.load_default(62)
d.text((36, 96), "Weltraum-", font=schrift, fill=(240, 248, 255))
d.text((36, 166), "spiel", font=schrift, fill=(120, 220, 255))
b.save("android_modul/res/drawable-xhdpi/tv_banner.png")
