"""Macht aus der Milchstrassenkarte der NASA (Zeichnung nach Messungen, NASA/JPL-Caltech/R. Hurt, ssc2008-10a) die Bilder und
Punkte fuer den Blick von aussen und fuer die Karte der ganzen Milchstrasse.
Aufruf: python3 galaxie_backen.py ssc2008-10a.tif grafik ZIELORDNER"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

MITTE = (1197.1, 1331.7)  # Bildpunkt der Milchstrassenmitte, aus dem Vergleich mit der beschrifteten Karte
LJ = 26700 / 474.1        # Lichtjahre je Bildpunkt: die Sonne steht 474 Punkte unter der Mitte
HALB = 60000.0            # Das fertige Bild reicht so weit nach jeder Seite

q = np.asarray(Image.open(sys.argv[1]).convert("RGB"), float) / 255
n = 1024
g = (np.arange(n) + .5) / n * 2 - 1
x, y = np.meshgrid(g, g)
b = np.stack([nd.map_coordinates(nd.gaussian_filter(q[..., k], .8), [MITTE[1] + y * HALB / LJ, MITTE[0] + x * HALB / LJ], order=1, mode="constant") for k in range(3)], -1)
r = np.hypot(x, y) * HALB
rand = np.clip((59000 - r) / 17000, 0, 1)
b = np.clip((b - .035) / .965, 0, 1) * (rand * rand * (3 - 2 * rand))[..., None]
# Der gleichmaessige blaue Schleier tritt zurueck, Arme und Staub kommen heraus.
grob = nd.gaussian_filter(b, (22, 22, 0))
b = np.clip(b * .95 + .5 * (b - grob), 0, 1)
b *= np.clip(.55 + .9 * b.max(-1, keepdims=True), 0, 1.05)
b = np.clip(b, 0, 1)
Image.fromarray((b * 255).astype("uint8")).save(f"{sys.argv[2]}/galaxie.jpg", quality=90)

# Leuchtende Punkte im Raum: in den hellen Armen dicht, dazwischen duenn. Jeder steht fuer sehr viele Sterne.
z = np.random.default_rng(5)
h = b.max(-1)
fein = np.clip(h - nd.gaussian_filter(h, 9), 0, 1)
p = (h ** 1.3 * .5 + fein * 5) * (r < 57000)
p /= p.sum()
N = 3600
i = z.choice(n * n, N, replace=False, p=p.ravel())
px = x.ravel()[i] + z.normal(0, .001, N)
py = y.ravel()[i] + z.normal(0, .001, N)
rr = np.hypot(px, py) * HALB
bauch = 5200 * np.exp(-(rr / 6500) ** 2)
hoch = z.laplace(0, 1, N) * (330 + rr * .004) + z.normal(0, 1, N) * bauch * .62
f = b.reshape(-1, 3)[i]
f = f / np.maximum(f.max(1, keepdims=True), .05)
f = .45 + .55 * f
m = np.maximum(z.exponential(.55, N), .02) + .1
m = 1.6 - 1.4 * m
np.concatenate([px[:, None], hoch[:, None] / HALB, py[:, None], m[:, None], f], 1).astype("<f4").tofile(f"{sys.argv[3]}/galaxie.punkte")
print("fertig", b.mean((0, 1)))
