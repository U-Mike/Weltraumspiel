#!/usr/bin/env python3
"""Erzeugt Landschaften, die sich nahtlos wiederholen: Mond, Mars-Canyon, Klippe auf dem Merkur, Eis, Lava, Erde, Wolkenmeere.
Licht, Schatten und Farben stecken fertig in der Karte. Die Sonnenrichtungen muessen zu skripte/flug/himmel.gd passen.

Ergebnis je Landschaft: grafik/gelaende_NAME.jpg und ROH/NAME.gel (Hoehen alle 10 m), daraus baut
werkzeuge/gelaende_bauen.gd die Netze.   Aufruf: gelaende_backen.py ROHORDNER [NAME ...]   (braucht scipy)

Im freien Flug wandert die Sonne. Dafuer gibt es zusaetzlich grafik/grund_NAME.jpg (Farbe ohne Licht) und grafik/licht_NAME.png:
Rot und Gruen sagen, wie hoch die Sonne morgens und abends stehen muss, damit sie diese Stelle trifft (Wurzel aus Winkel / 90 Grad),
Blau und Alpha, wie stark der Boden zum Aufgangspunkt und zum hoechsten Punkt der Bahn geneigt ist. Die Bahnen (WEGE) stehen auch in
skripte/flug/tageszeit.gd."""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

roh = sys.argv[1]
RASTER = 10.0
# Aufgang (Grad, 0 = vorn, rechts herum), Seite, zu der die Bahn kippt, und ihre groesste Hoehe. Alle gehen durch die Sonne, mit der die Karte gerechnet ist.
WEGE = {"mond": (-39.56, -1, 62), "mars": (156.93, -1, 62), "jupiter": (-49.75, -1, 62), "merkur": (55.08, 1, 62), "enceladus": (-115.38, -1, 62),
        "pluto": (-109.31, -1, 62), "venusboden": (-22.79, -1, 72), "erde": (-37.08, -1, 62)}


def bahn(name):
    a, seite, hoch = WEGE[name]; a = np.radians(a); b = a + seite * np.pi / 2; t = np.radians(hoch)
    return np.array([np.sin(a), 0, -np.cos(a)]), np.array([np.sin(b) * np.cos(t), np.sin(t), -np.cos(b) * np.cos(t)])


def srgb(f):
    f = np.clip(f, 0, 1)
    return (np.where(f <= .0031308, f * 12.92, 1.055 * f ** (1 / 2.4) - .055) * 255 + .5).astype(np.uint8)


def stufe(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Land:
    """gx, gz: Groesse in Metern, je: Meter je Bildpunkt. Felder sind [z, x]."""
    def __init__(s, gx, gz, je, keim):
        s.gx, s.gz, s.je = gx, gz, je
        s.nx, s.nz = round(gx / je), round(gz / je)
        s.rng = np.random.default_rng(keim)
        s.x, s.z = np.meshgrid((np.arange(s.nx) + .5) * je, (np.arange(s.nz) + .5) * je)
        s.fk = np.hypot(np.fft.fftfreq(s.nz, je)[:, None], np.fft.fftfreq(s.nx, je)[None])

    def rauschen(s, gross, klein, steil=1.9, streck=(1., 1.)):
        """Gleichmaessiges Rauschen mit Wellenlaengen zwischen gross und klein (Meter), Streuung 1."""
        fk = np.hypot(np.fft.fftfreq(s.nz, s.je)[:, None] * streck[1], np.fft.fftfreq(s.nx, s.je)[None] * streck[0])
        w = np.where(fk > 0, np.maximum(fk, 1 / gross) ** -steil, 0) * np.exp(-(fk * klein) ** 2) * (fk * gross > .45)
        r = np.fft.ifft2(np.fft.fft2(s.rng.standard_normal((s.nz, s.nx))) * w).real
        return r / r.std()

    def krater(s, h, anzahl, kl, gr, tief=.20, rand=.055, hoch=2.2, alt=.5):
        hell = np.zeros_like(h)
        for _ in range(anzahl):
            r = min(gr, kl * s.rng.random() ** (-1 / hoch)); cx, cz = s.rng.random(2) * (s.gx, s.gz)
            n = int(r * 2.6 / s.je) + 1
            iz, ix = np.arange(-n, n + 1) + int(cz / s.je), np.arange(-n, n + 1) + int(cx / s.je)
            X, Z = np.meshgrid((ix + .5) * s.je - cx, (iz + .5) * s.je - cz)
            w = np.arctan2(Z, X); d = np.hypot(X, Z) / r * (1 + .05 * np.sin(w * 3 + cx) + .04 * np.sin(w * 5 + cz))
            frisch = s.rng.random() ** 2 * (1 - alt) + (1 - alt) * .4
            f = tief * r * (.45 + .55 * frisch); f = 60 * np.tanh(f / 60)
            innen = -f * (1 - np.clip(d, 0, 1) ** 2.6) + (f * .22 * np.exp(-(d * 5) ** 2) if r > 90 else 0)
            wall = rand * r * np.exp(-np.abs(d - 1) * np.where(d < 1, 9, 3.6)) * (.5 + .5 * frisch)
            gz_, gx_ = np.ix_(iz % s.nz, ix % s.nx)
            weich = np.exp(-np.clip(d - 1, 0, 9) * 2) * .55
            boden = h[gz_, gx_]; mittel = boden.mean()
            h[gz_, gx_] = boden * (1 - weich) + (boden * .35 + mittel * .65) * weich + innen + wall
            hell[gz_, gx_] += frisch * np.exp(-np.abs(d - 1) * 2.4) * .5
        return hell

    def licht(s, h, sonne, weit, weich=.035):
        """Sonnenlicht mit Schlagschatten, dazu Verdunklung in Senken."""
        so = np.array(sonne, float); so /= np.linalg.norm(so)
        dz, dx = [(np.roll(h, -1, a) - np.roll(h, 1, a)) / (2 * s.je) for a in (0, 1)]
        n = np.stack([-dx, np.ones_like(h), -dz], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
        lam = np.clip(n @ so, 0, 1)
        flach = np.hypot(so[0], so[2]); rx, rz, st = so[0] / flach, so[2] / flach, so[1] / flach
        frei = np.ones_like(h) * 9; d = s.je * 1.5
        while d < weit:                                  # Schritte werden nach aussen groesser
            o = nd.shift(h, (-rz * d / s.je, -rx * d / s.je), order=1, mode="grid-wrap")
            frei = np.minimum(frei, st - (o - h) / d)
            d *= 1.035; d += s.je * .4
        sch = stufe(frei, -weich, weich)
        ao = np.ones_like(h)
        for w_, k in ((6, .5), (18, .35), (60, .35)):
            ao *= np.clip(1 + k * (h - nd.gaussian_filter(h, w_ / s.je, mode="wrap")) / w_ * 2.4, .35, 1.12)
        return lam * sch, ao, n

    def grund(s, name, farbe, guete=88):
        Image.fromarray(srgb(farbe)).save(f"grafik/grund_{name}.jpg", quality=guete)

    def tageslauf(s, name, h, weit):
        """Ab welchem Winkel der Bahn die Sonne jede Stelle morgens und abends erreicht, halb so fein wie die Karte."""
        aufgang, oben = bahn(name)
        h = (h[::2, ::2] + h[1::2, ::2] + h[::2, 1::2] + h[1::2, 1::2]) / 4; je = s.je * 2
        dz, dx = [(np.roll(h, -1, a) - np.roll(h, 1, a)) / (2 * je) for a in (0, 1)]
        n = np.stack([-dx, np.ones_like(h), -dz], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
        winkel = np.radians([0, 1, 2, 3.5, 5, 7, 9.5, 12, 15, 18, 22, 26, 31, 36, 42, 49, 57, 66, 77, 90]); r = []
        for vor in (1, -1):
            ab = np.zeros_like(h); davor = None
            for i, w in enumerate(winkel):
                so = aufgang * vor * np.cos(w) + oben * np.sin(w); flach = np.hypot(so[0], so[2])
                rx, rz, st = so[0] / flach, so[2] / flach, so[1] / flach; frei = np.ones_like(h) * 9; d = je * 1.2
                while d < weit and d * st < np.ptp(h):
                    o = nd.shift(h, (-rz * d / je, -rx * d / je), order=1, mode="grid-wrap")
                    frei = np.minimum(frei, st - (o - h) / d); d *= 1.07; d += je * .5
                if davor is not None:                    # Zwischen zwei Winkeln liegt der Durchgang dort, wo frei gerade 0 wird.
                    t = np.clip(-davor / np.maximum(frei - davor, 1e-6), 0, 1)
                    ab = np.where((davor < 0) & (frei >= 0), winkel[i - 1] + t * (w - winkel[i - 1]), np.where(frei < 0, w, ab))
                davor = frei
            r.append(np.sqrt(ab / (np.pi / 2)))
        b = np.stack([r[0], r[1], n @ aufgang * .5 + .5, n @ oben * .5 + .5], 2)
        Image.fromarray((np.clip(b, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(f"grafik/licht_{name}.png", optimize=True)

    def speichern(s, name, h, farbe, guete=88):
        Image.fromarray(srgb(farbe)).save(f"grafik/gelaende_{name}.jpg", quality=guete)
        g = nd.gaussian_filter(h, RASTER / s.je * .35, mode="wrap")
        nx, nz = round(s.gx / RASTER), round(s.gz / RASTER)
        iz, ix = np.meshgrid(np.arange(nz) * RASTER / s.je - .5, np.arange(nx) * RASTER / s.je - .5, indexing="ij")
        r = nd.map_coordinates(g, [iz, ix], order=1, mode="grid-wrap").astype("<f4")
        with open(f"{roh}/{name}.gel", "wb") as d:
            np.array([nx, nz], "<i4").tofile(d); r.tofile(d)
        print(name, farbe.shape, "Hoehen %.0f bis %.0f, Mittel %.0f" % (r.min(), r.max(), r.mean()))


def bauen_mond():
    l = Land(2560, 2560, 1.25, 11)
    h = l.rauschen(1300, 160, 2.2) * 26
    berg = np.clip(l.rauschen(900, 40, 1.9) - .75, 0, None); h += berg * 62
    hell = l.krater(h, 26, 95, 270, .19) + l.krater(h, 260, 16, 95, .21) + l.krater(h, 2600, 4.5, 16, .20)
    h += l.rauschen(70, 6, 1.5) * .55
    h -= np.median(h) + 62
    li, ao, n = l.licht(h, (-.62, .36, -.45), 700)
    ton = .30 + .030 * l.rauschen(500, 30) + .012 * l.rauschen(30, 3, 1.2) + .055 * np.clip(hell, 0, 1.6)
    ton += .05 * stufe(1 - n[..., 1], .10, .35)
    f = np.clip(ton, .1, .6)[..., None] * (li[..., None] * np.array([1.55, 1.48, 1.38]) * 1.35 + (.030 * ao)[..., None] * np.array([.8, 1., 1.5]))
    l.grund("mond", np.clip(ton, .1, .6)[..., None] * np.ones(3) * ao[..., None] ** .6); l.tageslauf("mond", h, 900)
    l.speichern("mond", h, f * ao[..., None] ** .5)


def bauen_mars():
    """Tiefer Canyon laengs z mit Stufen im Fels, Seitentaelern und Geroell."""
    l = Land(1600, 3200, 1.5625, 23)
    p = 2 * np.pi * l.z / l.gz
    mitte = 800 + 150 * np.sin(p * 2 + .6) + 85 * np.sin(p * 5 + 1.9) + 34 * np.sin(p * 9)
    halb = 122 + 26 * np.sin(p * 3 + 2.2) + 16 * np.sin(p * 7 + .4)
    q = np.abs(l.x - mitte) + l.rauschen(260, 26, 1.7) * 21 + l.rauschen(60, 8, 1.5) * 4.5
    w = np.clip((q - halb) / 175, 0, 1.35)                       # 0 = Talrand, 1 = Kante oben
    kn = w * 6.0; stf = np.floor(kn) + stufe(kn - np.floor(kn), .42, .98)
    h = np.where(w < 1, (stf * .62 + kn * .38) / 6.0, 1 + (w - 1) * .10) * 235
    h += l.rauschen(420, 50, 2.0) * np.where(w < .02, 4.0, 7.0) + np.clip(.12 - w, 0, 1) * 0
    fuss = np.clip(1 - np.abs(w - .06) / .16, 0, 1); h += fuss * (9 + 4 * l.rauschen(45, 9, 1.4))   # Schutthang
    duene = np.sin((l.z + 26 * np.sin(p * 4) + l.rauschen(200, 60) * 9) * 2 * np.pi / (3200 / 64)) * stufe(.05 - w, 0, .05)
    h += duene * 2.2
    hell = l.krater(h, 60, 10, 46, .16, alt=.75) + l.krater(h, 500, 3.5, 10, .16, alt=.6)
    h += l.rauschen(30, 4, 1.3) * .6
    h -= 78
    li, ao, n = l.licht(h, (.55, .62, .45), 620, .06)
    band = .5 + .5 * np.sin(h * .21 + 1.4 * np.sin(h * .073) + l.rauschen(500, 90) * .5)
    fels = np.array([.36, .125, .055])[None, None] * (.72 + .55 * band[..., None]) + np.array([.10, .055, .03]) * (band ** 4)[..., None]
    sand = np.array([.52, .235, .105]) * (1 + .07 * l.rauschen(260, 18) + .05 * duene)[..., None]
    steil = stufe(1 - n[..., 1], .10, .34)[..., None]
    alb = sand * (1 - steil) + fels * steil
    alb = alb * (1 + .05 * l.rauschen(16, 3, 1.1) + .10 * np.clip(hell, 0, 1))[..., None]
    f = alb * (li[..., None] * np.array([1.75, 1.55, 1.30]) + (.34 * ao)[..., None] * np.array([1.0, .74, .58]))
    l.grund("mars", alb * ao[..., None] ** .8); l.tageslauf("mars", h, 800)
    l.speichern("mars", h, f * ao[..., None] ** .6)


def wolken(name, dunkel, hell, tief, sonne, schatten, guete=90):
    """Wolkenmeer: weiche Ballen, von der Seite beleuchtet. Alle Wolkenmeere haben dieselbe Form, nur andere Farben.
    Darum gibt es das Netz nur einmal (gelaende_jupiter.res)."""
    l = Land(2560, 2560, 2.5, 5)
    grob = l.rauschen(1300, 260, 2.4, (1.5, .8))
    ball = np.zeros_like(grob)
    for g, a in ((520, 1.), (240, .50), (110, .22), (50, .09)):   # Blumenkohl: gefaltete Betraege statt Wellen
        r = l.rauschen(g, g * .30, 1.6); ball += np.minimum(np.abs(r), 1.6) * a
    ball = (ball - ball.mean()) / ball.std()
    h = grob * 30 + ball * 17 * (.55 + .45 * stufe(grob, -1.2, .6))
    turm = np.clip(l.rauschen(700, 90, 2.0) - 1.35, 0, None); h += 60 * np.tanh(turm * 1.4) * (1 + .25 * ball)
    h = nd.gaussian_filter(h, 3.2, mode="wrap") - np.median(h) - 70
    li, ao, n = l.licht(h, (-.70, .42, -.30), 900, .30)
    ao = ao ** .55
    t = stufe(l.rauschen(1500, 200, 2.2, (2.6, .7)) * .6 + grob * .5 + ball * .12, -1.1, 1.2)[..., None]
    alb = np.array(dunkel) * (1 - t) + np.array(hell) * t
    alb += np.array(tief) * stufe(-grob, .8, 1.8)[..., None]
    durch = stufe(ball, -.5, 1.6)[..., None]
    f = alb * (li[..., None] * np.array(sonne) * 1.05 + (.24 + .16 * durch) * ao[..., None] * np.array(schatten))
    l.grund(name, alb * ao[..., None] ** .4 * (.9 + .2 * durch), guete)
    if name == "jupiter":
        l.tageslauf(name, h, 1100)
    l.speichern(name, h, f, guete)


def bauen_jupiter():
    wolken("jupiter", (.50, .235, .105), (.90, .80, .66), (.16, .02, -.03), (1.25, 1.05, .84), (1.0, .86, .82))


def bauen_venus():
    wolken("venus", (.62, .42, .13), (.92, .80, .45), (.10, -.04, -.06), (1.22, 1.08, .74), (1.0, .82, .55))


def bauen_neptun():
    wolken("neptun", (.035, .11, .42), (.26, .52, .88), (-.02, -.05, -.12), (.95, 1.08, 1.22), (.50, .78, 1.25))


def klippe(z):
    """Verlauf der grossen Klippe auf dem Merkur. Dieselbe Formel steht in skripte/flug/merkur.gd."""
    p = 2 * np.pi * z / 2560
    return 1500 + 95 * np.sin(p + .5) + 48 * np.sin(p * 3 + 1.7)


def bauen_merkur():
    """Verkraterte Ebene mit einer hohen Klippe laengs z. Die Sonne steht flach hinter der Klippe, davor liegt ein breiter Schatten."""
    l = Land(2560, 2560, 1.25, 31)
    h = l.rauschen(1100, 140, 2.1) * 13 + np.clip(l.rauschen(700, 40, 1.9) - 1.0, 0, None) * 26
    hell = l.krater(h, 16, 70, 170, .17) + l.krater(h, 240, 16, 80, .20) + l.krater(h, 2400, 4.5, 15, .20)
    d = l.x - klippe(l.z) + l.rauschen(170, 20, 1.7) * 9 + l.rauschen(40, 6, 1.4) * 1.6       # Abstand hinter der Kante
    d = np.where(d < -1500, d + 2560, d)
    wand = stufe(d, -34, 26); zurueck = 1 - stufe(d, 120, 1050)
    h += 138 * wand * zurueck
    h += stufe(-np.abs(d + 48), -46, 0) * (6 + 4 * np.abs(l.rauschen(36, 7, 1.4)))              # Schutt am Fuss
    h += l.rauschen(60, 6, 1.5) * .6
    h -= np.median(h) + 40
    li, ao, n = l.licht(h, (.86, .34, -.38), 640, .02)
    ton = .27 + .024 * l.rauschen(500, 30) + .012 * l.rauschen(30, 3, 1.2) + .085 * np.clip(hell, 0, 1.6)
    steil = stufe(1 - n[..., 1], .10, .40); ton = ton * (1 - .18 * steil) + .03 * steil * l.rauschen(24, 4, 1.2)
    f = np.clip(ton, .08, .6)[..., None] * np.array([1.08, .98, .86]) * (li[..., None] * np.array([2.7, 2.42, 2.0]) * 1.5 + (.055 * ao)[..., None] * np.array([.75, .95, 1.6]))
    l.grund("merkur", np.clip(ton, .08, .6)[..., None] * np.array([1.08, .98, .86]) * ao[..., None] ** .6); l.tageslauf("merkur", h, 1000)
    l.speichern("merkur", h, f * ao[..., None] ** .5)


def zellen(l, anzahl, keim):
    """Abstand zur naechsten Zellgrenze (Meter) und Nummer der Zelle, nahtlos."""
    from scipy.spatial import cKDTree
    p = np.random.default_rng(keim).random((anzahl, 2)) * (l.gx, l.gz)
    alle = np.concatenate([p + (i * l.gx, j * l.gz) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    d, nr = cKDTree(alle).query(np.stack([l.x + l.wx, l.z + l.wz], 2).reshape(-1, 2), k=2, workers=-1)
    return ((d[:, 1] - d[:, 0]) * .5).reshape(l.x.shape), (nr[:, 0] % anzahl).reshape(l.x.shape)


def tiger(z, i):
    """Mitte der Tigerstreifen auf Enceladus. Dieselbe Formel steht in skripte/flug/enceladus.gd."""
    p = 2 * np.pi * z / 2560
    return 427 + 853 * i + 70 * np.sin(p + 1.3 * i) + 34 * np.sin(p * 3 + 2.1 * i)


def bauen_enceladus():
    """Helles Eis mit Rippen und drei tiefen, blauen Spalten laengs z, den Tigerstreifen."""
    l = Land(2560, 2560, 1.25, 41)
    h = l.rauschen(1000, 120, 2.2) * 17
    rippe = np.abs(l.rauschen(240, 26, 1.9, (1.0, .30))); h += (1 - np.minimum(rippe, 1)) ** 2 * 7      # laengliche Grate
    h += l.rauschen(70, 14, 1.8) * .7
    hell = l.krater(h, 10, 40, 110, .10, alt=.9)
    blau = np.zeros_like(h)
    for i in range(3):
        d = l.x - tiger(l.z, i); d = np.abs((d + 1280) % 2560 - 1280) + l.rauschen(120, 14, 1.7) * 5
        h += 16 * np.exp(-((d - 74) / 26) ** 2) - 74 * (1 - stufe(d, 16, 60))                       # Wulst am Rand, tiefer Spalt
        blau = np.maximum(blau, 1 - stufe(d, 18, 92))
    riss = np.abs(l.rauschen(420, 20, 1.8)); spalte = 1 - stufe(riss, .0, .035); h -= spalte * 5; blau = np.maximum(blau, spalte * .75)
    h += l.rauschen(26, 4, 1.3) * .35
    h -= np.median(h) + 46
    li, ao, n = l.licht(h, (-.60, .40, .52), 620, .05)
    alb = np.array([.80, .84, .88]) * (1 + .035 * l.rauschen(300, 20) + .03 * l.rauschen(14, 3, 1.1))[..., None]
    alb = alb * (1 - blau[..., None]) + np.array([.16, .52, .68]) * blau[..., None]
    f = alb * (li[..., None] * np.array([1.18, 1.12, 1.02]) + (.19 * ao)[..., None] * np.array([.62, .92, 1.40]) + (.10 * blau * ao)[..., None] * np.array([.2, .9, 1.3]))
    l.grund("enceladus", alb * (1 + blau[..., None] * np.array([.03, .15, .2])) * ao[..., None] ** .65); l.tageslauf("enceladus", h, 800)
    l.speichern("enceladus", h, f * ao[..., None] ** .5)


def bauen_pluto():
    """Ebene aus Stickstoffeis mit grossen Zellen, dazwischen Berge aus Wassereis."""
    l = Land(2560, 2560, 1.25, 51)
    l.wx, l.wz = l.rauschen(400, 40, 2.0) * 15, l.rauschen(400, 40, 2.0) * 15
    d, nr = zellen(l, 70, 7); fd, _ = zellen(l, 700, 8)
    berg = stufe(l.rauschen(1500, 220, 2.6) + .16 * l.rauschen(120, 16, 1.8), .95, 1.45)               # wo Gebirge steht
    h = 7 * stufe(d, 0, 46) + 1.2 * stufe(fd, 0, 10) + l.rauschen(700, 120, 2.2) * 2.4
    zack = np.zeros_like(h)
    for g, a in ((420, 1.), (200, .45), (90, .18), (40, .07)): r = np.abs(l.rauschen(g, g * .16, 1.7)); zack += (1 - np.minimum(r, 1.4)) * a
    zack = (zack - zack.min()) / (zack.max() - zack.min()); h += berg * (18 + 112 * zack ** 1.25)
    h += l.rauschen(24, 4, 1.3) * .3 * (1 + 2 * berg)
    h -= np.median(h) + 52
    li, ao, n = l.licht(h, (-.62, .36, .42), 700, .035)
    zt = np.random.default_rng(3).random(70)[nr]
    eis = np.array([.86, .76, .64]) * (.90 + .13 * zt + .02 * l.rauschen(60, 6, 1.4))[..., None]
    eis = eis * (1 - .42 * (1 - stufe(d, 0, 7)) - .10 * (1 - stufe(fd, 0, 3)))[..., None]
    rot = np.array([.34, .17, .10]); grau = np.array([.58, .56, .56]); st = stufe(1 - n[..., 1], .08, .40)[..., None]
    fels = grau * (1 - st) + rot * st; fels = fels * (1 + .08 * l.rauschen(20, 3, 1.2))[..., None]
    b = stufe(berg, .05, .5)[..., None]; alb = eis * (1 - b) + fels * b
    f = alb * (li[..., None] * np.array([1.16, 1.06, .96]) + (.10 * ao)[..., None] * np.array([.55, .78, 1.45]))
    l.grund("pluto", alb * ao[..., None] ** .6); l.tageslauf("pluto", h, 900)
    l.speichern("pluto", h, f * ao[..., None] ** .5)


def bauen_venusboden():
    """Unter den Wolken: dunkler Basalt in orangem Daemmerlicht, Lavastroeme und ein Vulkan in der Mitte."""
    l = Land(2560, 2560, 1.25, 61)
    r = np.hypot(l.x - 1280, l.z - 1280); w = np.arctan2(l.z - 1280, l.x - 1280)
    h = l.rauschen(1100, 130, 2.2) * 15 + np.abs(l.rauschen(260, 30, 1.9)) * 9
    kegel = 215 * np.clip(1 - r / 560, 0, 1) ** 1.45 * (1 + .05 * np.sin(w * 9 + r * .01) + .03 * np.sin(w * 17))
    kegel = np.where(r < 74, np.minimum(kegel, 150 + (r / 74) ** 2 * 26 - 34 * (r < 60)), kegel); h = h * np.clip(r / 520, .15, 1) + kegel
    strom = np.abs(l.rauschen(900, 60, 2.1) + .05 * l.rauschen(80, 10, 1.6)); breit = 1 - stufe(strom, .022, .062)
    rinne = 1 - stufe(strom, .02, .10); h -= rinne * 9 * (r > 300)
    arme = np.abs(((w * 5 / (2 * np.pi) + .10 * np.sin(r * .013) + .05 * l.rauschen(160, 20, 1.8)) % 1) - .5) * 2 * np.pi * r / 5   # fuenf Stroeme am Hang
    hang = (1 - stufe(arme, 5, 13 + r * .012)) * (r > 60) * (1 - stufe(r, 560, 760)); h -= hang * 5
    h += l.rauschen(46, 5, 1.4) * .9
    h -= np.median(h) + 46
    li, ao, n = l.licht(h, (-.45, .80, -.40), 260, .6)
    glut = np.maximum(np.maximum(breit * (r > 330), hang), (1 - stufe(r, 56, 72)))
    schein = nd.gaussian_filter(glut, 22, mode="wrap") * 1.5 + nd.gaussian_filter(glut, 7, mode="wrap") * .8
    alb = (.105 + .018 * l.rauschen(300, 20) + .012 * l.rauschen(18, 3, 1.2))[..., None] * np.array([1.0, .80, .66])
    f = alb * ((.5 + .5 * li)[..., None] * np.array([2.3, 1.30, .60]) * (ao ** .8)[..., None] + schein[..., None] * np.array([2.6, .62, .08]))
    kruste = .62 + .38 * stufe(l.rauschen(26, 4, 1.4), -.9, .5)
    f = f * (1 - glut[..., None]) + (glut * kruste)[..., None] * np.array([1.0, .34, .035]) * 1.15 + (glut ** 3 * kruste ** 4)[..., None] * np.array([.2, .30, .06])
    eigen = (schein[..., None] * alb * np.array([2.6, .62, .08])) * (1 - glut[..., None]) + f * glut[..., None]   # leuchtet von selbst
    l.grund("venusboden", alb * (ao ** .8)[..., None] * (1 - glut[..., None]) + eigen); l.tageslauf("venusboden", h, 900)
    l.speichern("venusboden", h, f)


def bauen_erde():
    """Kueste mit Inseln, Waeldern, Wiesen und verschneiten Bergen. Das Meer ist eine glatte Flaeche."""
    l = Land(2560, 2560, 1.25, 71)
    grob = l.rauschen(1500, 240, 2.5)
    zack = np.zeros_like(grob)
    for g, a in ((520, 1.), (240, .46), (110, .20), (48, .08)): r = np.abs(l.rauschen(g, g * .16, 1.8)); zack += (1 - np.minimum(r, 1.4)) * a
    zack = (zack - zack.min()) / (zack.max() - zack.min())
    berg = stufe(grob, .15, 1.35)
    h = grob * 17 + 9 + l.rauschen(260, 40, 2.0) * 4.5 + berg * (16 + 150 * zack ** 1.35) + l.rauschen(40, 6, 1.4) * .5
    tiefe = np.clip(-h / 14, 0, 1)                                            # wie tief das Wasser ist
    see = h < 0; hoch = h.copy(); h = np.maximum(h, 0)
    li, ao, n = l.licht(h, (-.62, .42, -.45), 620, .05)
    fein = l.rauschen(16, 3, 1.1); fleck = l.rauschen(190, 14, 1.6)
    wald = stufe(fleck + .25 * l.rauschen(34, 6, 1.3), -.05, .30)[..., None] * (1 - stufe(hoch, 48, 78))[..., None] * stufe(hoch, 3.5, 7)[..., None]
    gras = np.array([.155, .235, .060]) * (1 + .10 * fleck + .07 * fein)[..., None] + np.array([.10, .055, .01]) * stufe(l.rauschen(420, 60), .2, 1.4)[..., None]
    baum = np.array([.034, .082, .026]) * (1 + .34 * l.rauschen(9, 3, 1.0))[..., None]
    alb = gras * (1 - wald) + baum * wald
    sand = 1 - stufe(hoch, 1.2, 3.8)[..., None]; alb = alb * (1 - sand) + np.array([.55, .45, .29]) * sand
    st = stufe(1 - n[..., 1], .13, .32); fels = np.maximum(st, stufe(hoch, 62, 92))[..., None]
    alb = alb * (1 - fels) + np.array([.24, .215, .19]) * (1 + .12 * fein + .10 * l.rauschen(60, 8, 1.4))[..., None] * fels
    schnee = (stufe(hoch + 9 * fleck, 84, 112) * (1 - stufe(1 - n[..., 1], .24, .46)))[..., None]; alb = alb * (1 - schnee) + np.array([.84, .87, .92]) * schnee
    f = alb * (li[..., None] * np.array([1.90, 1.72, 1.45]) + (.42 * ao)[..., None] * np.array([.62, .86, 1.25])) * ao[..., None] ** .5
    t = tiefe[..., None]; meer = np.array([.050, .30, .33]) * (1 - t) ** 1.5 + np.array([.010, .060, .155]) * (1 - (1 - t) ** 1.5)
    meer = meer * (.55 + .45 * li / li[see].max())[..., None] * (1 + .10 * l.rauschen(30, 5, 1.2, (1.0, .45)) + .05 * l.rauschen(200, 30))[..., None] * 1.25
    gischt = (stufe(hoch, -1.1, -.15) * (.55 + .45 * np.clip(l.rauschen(24, 4, 1.2), -1, 1)))[..., None]; meer = meer * (1 - gischt * .7) + np.array([.62, .72, .74]) * gischt * .7
    f = np.where(see[..., None], meer, f)
    l.grund("erde", np.where(see[..., None], meer / (.55 + .45 * li / li[see].max())[..., None] / 1.19, alb * ao[..., None] ** .7)); l.tageslauf("erde", h, 900)
    l.speichern("erde", h - 60, f)


for n in sys.argv[2:] or [k[6:] for k in list(globals()) if k.startswith("bauen_")]:
    globals()["bauen_" + n]()
