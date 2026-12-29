#!/usr/bin/env python3
"""Erzeugt die Planeten- und Mondkarten aus NASA-Bildern (Adressen in CREDITS.md).

Fuer Jupiter, Merkur und Pluto gibt es Weltkarten. Von Mars, Venus, Neptun, Io, Europa und Ganymed wird ein Foto der
ganzen Scheibe auf die Vorderseite der Kugel zurueckgerechnet, die Rueckseite ist gespiegelt. Im Spiel zeigt
darum immer die Seite mit u = 0.5 (im Netz -Z) zur Kamera.
Aufruf: planeten_backen.py ORDNER ZIELORDNER [PROBEBILD]
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

Image.MAX_IMAGE_PIXELS = None
q, z = sys.argv[1], sys.argv[2]
fertig = {}


def lade(n):
    return np.asarray(Image.open(f"{q}/{n}").convert("RGB")).astype(np.float32) / 255


def speichern(n, b, gr, guete=90):
    i = Image.fromarray((np.clip(b, 0, 1) * 255 + .5).astype(np.uint8)).resize(gr, Image.LANCZOS)
    i.save(f"{z}/{n}.jpg", quality=guete)
    fertig[n] = i


def kugel(b, h):
    v, u = np.meshgrid((np.arange(h) + .5) / h, (np.arange(2 * h) + .5) / (2 * h), indexing="ij")
    la, lo = (.5 - v) * np.pi, (u - .5) * 2 * np.pi
    return np.cos(la) * np.sin(lo), np.sin(la), np.cos(la) * np.cos(lo)


def scheibe(datei, mx, my, r, h=1024, dreh=0., mindest=.42, saett=1.):
    """Foto einer Scheibe -> Weltkarte ohne die Beleuchtung des Fotos."""
    b = lade(datei)
    x, y, t = kugel(b, h)
    w = np.radians(dreh)
    px, py = x * np.cos(w) - y * np.sin(w), x * np.sin(w) + y * np.cos(w)
    rand = np.minimum(1, .972 / np.maximum(np.hypot(px, py), 1e-6))
    k = np.stack([nd.map_coordinates(b[..., c], [my - py * r * rand, mx + px * r * rand], order=1, mode="nearest") for c in range(3)], 2)
    # Verlauf von Hell nach Dunkel schaetzen und herausrechnen, aber nur so weit das Foto noch Zeichnung hat.
    vorn = t > .15
    n = np.stack([np.ones(vorn.sum()), px[vorn], py[vorn], t[vorn]], 1)
    lum = k.mean(2)[vorn]
    a = np.linalg.lstsq(n, lum, rcond=None)[0]
    hell = a[0] + a[1] * px + a[2] * py + a[3] * np.abs(t)
    hell = hell / np.percentile(hell[vorn], 95)
    k = k / np.clip(hell, mindest, 1.2)[..., None]
    # Wo das Foto schwarz ist, stehen die Farben der hellen Seite. Im Spiel liegt dort ohnehin die Nacht.
    gut = (hell > mindest * .8) & (np.hypot(px, py) < .97)
    mittel = (k * gut[..., None]).sum((0, 1)) / gut.sum()
    zeile = (k * gut[..., None]).sum(1) + mittel * h * .15
    zeile = nd.gaussian_filter1d(zeile / (gut.sum(1) + h * .15)[:, None], h / 40, axis=0)
    misch = nd.gaussian_filter(np.clip((hell - mindest * .55) / (mindest * .5), 0, 1), h / 90)[..., None]
    k = k * misch + zeile[:, None] * (1 - misch)
    g = k.mean(2, keepdims=True)
    return g + (k - g) * saett


# --- Weltkarten
j = lade("jupiter_gross.jpg")
g = nd.gaussian_filter(j, (2.5, 2.5, 0))
j = np.clip(j + (j - g) * .9, 0, 1) ** 1.25 * np.array([1.06, .98, .90])
speichern("jupiter", j, (2048, 1024), 91)

m = np.asarray(Image.open(f"{q}/merkur_gross.jpg").convert("RGB")).astype(np.float32) / 255
g = m @ np.array([.45, .40, .15])                    # Falschfarben fast ganz zu Grau, nur ein warmer Hauch bleibt
g = np.where(g < .02, np.median(g), g)
m = np.clip(.40 + (g - np.median(g)) * 1.15, 0, 1)[..., None] * np.array([1.05, .98, .90]) + (m - g[..., None]) * .05
speichern("merkur", m, (1024, 512))

p = lade("pluto_gross.jpg")                           # Der Sueden lag bei der Ankunft der Sonde im Dunkeln
da = nd.binary_erosion(p.max(2) > .06, iterations=16)
leer = nd.distance_transform_edt(~da, return_distances=True, return_indices=True)
fuell = nd.gaussian_filter(p[leer[1][0], leer[1][1]], (9, 60, 0), mode=("nearest", "wrap", "nearest")) * .5 + np.array([.62, .52, .47]) * .5
rausch = np.random.default_rng(3).standard_normal(p.shape[:2])
rausch = sum(nd.gaussian_filter(rausch, s, mode="wrap") * s for s in (2, 5, 12))
fuell = fuell * (.86 + .10 * rausch / rausch.std())[..., None]
misch = np.clip(leer[0] / 24, 0, 1)[..., None]
speichern("pluto", p * (1 - misch) + fuell * misch, (1024, 512))

# --- Scheibenfotos: Mitte und Radius in Bildpunkten
mars = scheibe("d_mars.jpg", 640, 640, 632, mindest=.45, saett=.88)
speichern("mars", np.clip(mars, 0, 1) * np.array([1.0, .97, .93]), (2048, 1024), 88)
v = scheibe("d_venus.jpg", 564, 548, 466, 512, mindest=.5)
g = nd.gaussian_filter(v, (14, 14, 0))
v = .74 * np.array([1.0, .88, .66]) + (v - v.mean((0, 1))) * .8 + (v - g) * 1.6
speichern("venus", v, (1024, 512))
n = scheibe("d_neptun.jpg", 508, 523, 447, 512, mindest=.5, saett=.80)
speichern("neptun", np.clip(n, 0, 1) ** .95, (1024, 512))
speichern("io", np.clip(scheibe("d_io.jpg", 640, 640, 633, 512, mindest=.6), 0, 1) * np.array([1.0, .90, .72]), (512, 256))
speichern("europa", scheibe("d_europa.jpg", 1150, 1198, 1060, 512, dreh=-35, mindest=.4), (512, 256))
speichern("ganymed", scheibe("d_ganymed.jpg", 330, 392, 386, 512, mindest=.7, saett=.7) * .85, (512, 256))

# --- Uranus sieht im sichtbaren Licht fast glatt aus: Farbe aus dem Voyager-Foto, dazu ein Hauch von Baendern
u = lade("uranus.jpg")[250:262, 245:265].mean((0, 1))
y = np.linspace(-1, 1, 256)[:, None, None]
b = u / u.max() * np.array([.80, .98, 1.0]) * .82 * (1 + .05 * np.cos(y * 7) + .025 * np.cos(y * 19) + .10 * np.clip(-y - .3, 0, 1))
speichern("uranus", np.repeat(b, 512, 1), (256, 128), 95)

if len(sys.argv) > 3:
    t = Image.new("RGB", (512 * 4, 256 * 3))
    for i, (n, b) in enumerate(fertig.items()):
        t.paste(b.resize((512, 256)), (i % 4 * 512, i // 4 * 256))
    t.save(sys.argv[3])
print({n: b.size for n, b in fertig.items()})
