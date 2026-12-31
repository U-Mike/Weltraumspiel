#!/usr/bin/env python3
"""Nebel aus Fotos von Hubble und Webb: Bilder (grafik/nebel_*) und raeumliche Netze (nebel_*.bin, daraus macht netze_bauen.gd die Netze).
Dazu die Lichtbahnen und die Gasscheibe des Schwarzen Lochs.
Die Fotos sind flach. Wie tief die Wolken in den Raum reichen, ist geschaetzt: Ring, Helix und Krebs werden zu Blasen, durch die man fliegen kann,
bei den Saeulen und in Carina steht der dichte Staub vor dem leuchtenden Himmel, Orion ist eine Hoehle.
Aufruf: python3 nebel_backen.py FOTOORDNER grafik ZIELORDNER_FUER_BIN"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

quelle, grafik, ziel = sys.argv[1:4]
GROSS = 2200.0 # halbe Breite im Spiel
FEIN = 56


def weich(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def laden(n, gr):
    return np.asarray(Image.open(f"{quelle}/{n}").convert("RGB").resize(gr, Image.LANCZOS)).astype(np.float32) / 255


def verlauf(h, w, r, innen, aussen):
    """1 in der Mitte, zum Bildrand unregelmaessig nach 0."""
    y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]
    f = nd.gaussian_filter(r.standard_normal((h, w)), min(h, w) / 14)
    d = (np.abs(x) ** 3.2 + np.abs(y) ** 3.2) ** (1 / 3.2) + f / f.std() * .05
    rand = np.minimum(1 - np.abs(x), 1 - np.abs(y))
    return (1 - weich(innen, aussen, d)) * weich(0, .06, rand)


def blatt(tiefe, hoch, uv, staerke, deckt):
    """Ein Gitter. tiefe: Feld in Spielmetern, positiv = zum Betrachter hin. uv: Rechteck im Bild."""
    n = FEIN + 1
    v, u = np.mgrid[0:1:n * 1j, 0:1:n * 1j]
    z = nd.map_coordinates(tiefe, [v * (tiefe.shape[0] - 1), u * (tiefe.shape[1] - 1)], order=1)
    p = np.stack([(u * 2 - 1) * GROSS, -(v * 2 - 1) * GROSS * hoch, z], -1)
    nx = np.cross(np.gradient(p, axis=1), -np.gradient(p, axis=0))
    nx /= np.linalg.norm(nx, axis=-1, keepdims=True) + 1e-9
    t = np.stack([uv[0] + u * uv[2], uv[1] + v * uv[3]], -1)
    f = np.broadcast_to(np.array([staerke, deckt, 0, 1.]), (n, n, 4))
    w = np.concatenate([p, nx, t, f], -1).reshape(-1, 12).astype("<f4")
    i = np.arange(n * n).reshape(n, n)
    a, b, c, d = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]
    return w, np.stack([a, b, c, a, c, d], -1).reshape(-1)


def schreiben(n, blaetter):
    w, idx, ab = [], [], 0
    for a, b in blaetter:
        w.append(a)
        idx.append(b + ab)
        ab += len(a)
    w, idx = np.concatenate(w), np.concatenate(idx).astype("<i4")
    with open(f"{ziel}/nebel_{n}.bin", "wb") as f:
        np.array([len(w), len(idx)], "<u4").tofile(f)
        w.tofile(f)
        idx.tofile(f)


def bild(n, b, art="jpg"):
    b = Image.fromarray((np.clip(b, 0, 1) * 255 + .5).astype(np.uint8))
    b.save(f"{grafik}/nebel_{n}.{art}", quality=91)
    print(n, b.size)


def hell(b, s):
    return nd.gaussian_filter(b.max(-1), s)


# --- Blasen: Mitte und Halbachsen der Ellipse im Foto (Anteile), Drehung in Grad, Tiefe
for n, datei, mx, my, a, b, w, tief in [
        ("ring", "ring-nebula-full_jpg.webp", .505, .49, .37, .28, 14, .80),
        ("helix", "helix.jpg", .51, .49, .36, .33, -35, .72),
        ("krebs", "crab-nebula-mosaic.webp", .50, .47, .50, .37, -38, .95)]:
    r = np.random.default_rng(5)
    f = laden(datei, (1024, 1024))
    f = np.clip(f - .035, 0, 1) * 1.04 * verlauf(1024, 1024, r, .80, 1.0)[..., None]
    bild(n, f)
    y, x = np.mgrid[0:1:256j, 0:1:256j]
    c, s = np.cos(np.radians(w)), np.sin(np.radians(w))
    dx, dy = x - mx, y - my
    rho = np.hypot((dx * c + dy * s) / a, (-dx * s + dy * c) / b)
    h = np.sqrt(np.clip(1.06 - rho ** 2, 0, 1)) * tief * GROSS * .62
    h = nd.gaussian_filter(h, 2)
    rauh = (hell(np.asarray(Image.fromarray((f * 255).astype(np.uint8)).resize((256, 256))) / 255., 4) - .3) * 380 * weich(0, .16, np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)))
    # Mitte der Wolke = Mitte des Netzes
    teile = [blatt(-h - rauh * .6, 1, (0, 0, 1, 1), .62, 0), blatt(h + rauh, 1, (0, 0, 1, 1), .62, 0)]
    for t, _ in teile:
        t[:, 0] -= (mx * 2 - 1) * GROSS
        t[:, 1] += (my * 2 - 1) * GROSS
    schreiben(n, teile)

# --- Orion: eine leuchtende Hoehle, davor duenne Schleier
r = np.random.default_rng(6)
f = laden("orion-nebula-xlarge_web.webp", (1024, 1024)) * verlauf(1024, 1024, r, .72, 1.0)[..., None]
bild("orion", f)
y, x = np.mgrid[-1:1:256j, -1:1:256j]
l = hell(np.asarray(Image.fromarray((f * 255).astype(np.uint8)).resize((256, 256))) / 255., 3)
hoehle = -1500 + 1700 * np.clip(x * x + y * y, 0, 1.4)
schreiben("orion", [blatt(hoehle - 500 * l, 1, (0, 0, 1, 1), .85, 0), blatt(hoehle * -.35 + 350 + 500 * l, 1, (.04, .04, .92, .92), .32, 0)])

# --- Staubwolken vor leuchtendem Himmel. Oben im Bild der Himmel, unten der Staub mit Deckkraft.
for n, datei, w, h in [("carina", "carina.png", 1536, 888), ("saeulen", "saeulen.png", 768, 1328)]:
    r = np.random.default_rng(7)
    f = laden(datei, (w, h))
    g = nd.gaussian_filter(f, (4, 4, 0))
    # Staub ist braun und orange, der Himmel blau.
    m = weich(-.02, .10, g[..., 0] - g[..., 2] * .92)
    m = nd.binary_closing(nd.binary_opening(m > .5, iterations=5), iterations=9)
    teil, zahl = nd.label(m) # Helle Sterne sind kein Staub: nur die grossen Stuecke behalten, Loecher darin fuellen.
    m = nd.binary_fill_holes(np.isin(teil, [i for i in range(1, zahl + 1) if (teil == i).sum() > .004 * w * h]))
    m = nd.gaussian_filter(m.astype(np.float32), 5)
    if n == "carina": # unter der Kante ist alles Staub
        m = np.maximum.accumulate(m, 0)
        m = nd.gaussian_filter(m, 3)
    frei = (1 - weich(.02, .25, nd.maximum_filter(m, 9)))[..., None]
    voll = f * 0
    for s in (120, 50, 22): # Luecken hinter dem Staub mit dem Himmel daneben fuellen
        z = nd.gaussian_filter(f * frei, (s, s, 0)) / (nd.gaussian_filter(frei, (s, s, 0)) + 1e-3)
        k = weich(.02, .3, nd.gaussian_filter(frei, (s, s, 0)))
        voll = voll * (1 - k) + z * k
    himmel = f * frei + voll * (1 - frei)
    rand = verlauf(h, w, r, .70, 1.0)[..., None]
    a = m[..., None] * rand
    oben = np.concatenate([himmel * rand, np.ones((h, w, 1))], -1) # Deckkraft zaehlt hier nicht, 0 loeschte das Bild
    unten = np.concatenate([f * a, a], -1)
    bild(n, np.concatenate([oben, unten]), "webp")
    klein = lambda q: np.asarray(Image.fromarray(q.astype(np.float32)).resize((256, 256), Image.BILINEAR))
    mk, lk = klein(m), nd.gaussian_filter(klein(f.max(-1)), 3)
    bauch = nd.gaussian_filter(mk, 12) * 700 + nd.gaussian_filter(mk, 4) * 260
    y, x = np.mgrid[-1:1:256j, -1:1:256j]
    vorn = bauch + (lk - .4) * 500 + (np.clip(y, -1, 1) * 900 if n == "carina" else y * 300) - 200
    hinten = -900 + 500 * (x * x + y * y) - lk * 200
    hoch = h / w
    gr = 1.0 if n == "carina" else .62
    teile = [blatt(hinten, hoch, (0, 0, 1, .5), 1, 0), blatt(vorn, hoch, (0, .5, 1, .5), 1, 1)]
    for t, _ in teile:
        t[:, :3] *= gr
    schreiben(n, teile)

# --- Schwarzes Loch: Lichtbahnen. Feld 1/r (r in Schwarzschildradien) ueber Winkel und Stossparameter.
# Zeile: b von 0 bis 12, dicht um 2,598 (dort faengt das Loch das Licht). Spalte: Winkel 0 bis 8 ab der Richtung, aus der das Licht kommt.
NB, NW = 192, 256
B0 = 1.5 * np.sqrt(3)
q = np.linspace(-1, 1, NB)
b = np.where(q < 0, B0 * (1 - q * q), B0 + (12 - B0) * q * q)
b = np.maximum(b, 1e-3)
dw = 8 / (NW - 1) / 16
u, v = np.zeros(NB), 1 / b
feld = np.zeros((NB, NW), "<f4")
tot, weg = np.zeros(NB, bool), np.zeros(NB, bool)
for i in range(NW):
    feld[:, i] = np.where(tot, 1, np.where(weg, 0, np.clip(u, 0, 1)))
    for _ in range(16):
        f1 = lambda u_: -u_ + 1.5 * u_ * u_
        k1u, k1v = v, f1(u)
        k2u, k2v = v + dw / 2 * k1v, f1(u + dw / 2 * k1u)
        k3u, k3v = v + dw / 2 * k2v, f1(u + dw / 2 * k2u)
        k4u, k4v = v + dw * k3v, f1(u + dw * k3u)
        u = np.where(tot | weg, u, u + dw / 6 * (k1u + 2 * k2u + 2 * k3u + k4u))
        v = np.where(tot | weg, v, v + dw / 6 * (k1v + 2 * k2v + 2 * k3v + k4v))
        tot |= u >= 1
        weg |= (u <= 0) & (v < 0)
feld.tofile(f"{ziel}/lichtbahnen.f32")
# Gasscheibe von oben: feine Bahnen mit Wirbeln
r = np.random.default_rng(8)
N = 512
y, x = np.mgrid[-1:1:N * 1j, -1:1:N * 1j]
rad, wi = np.hypot(x, y), np.arctan2(y, x)
f = sum(nd.gaussian_filter(r.standard_normal((256, 1024)), s, mode="wrap") * g for s, g in [((1.2, 26), 9), ((3, 50), 18), ((8, 34), 22)])
f = .5 + .5 * np.tanh(f / f.std() * .8)
d = nd.map_coordinates(f, [np.clip(rad, 0, 1) * 255, ((wi + 5 * np.log(rad + .1)) / (2 * np.pi) % 1) * 1024], order=1, mode="grid-wrap")
Image.fromarray((d * 255).astype(np.uint8)).save(f"{grafik}/gasscheibe.jpg", quality=92)
