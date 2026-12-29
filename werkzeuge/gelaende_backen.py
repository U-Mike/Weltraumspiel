#!/usr/bin/env python3
"""Erzeugt Landschaften, die sich nahtlos wiederholen: Mond, Mars-Canyon, Jupiters Wolkenmeer.
Licht, Schatten und Farben stecken fertig in der Karte. Die Sonnenrichtungen muessen zu skripte/flug/himmel.gd passen.

Ergebnis je Landschaft: grafik/gelaende_NAME.jpg und ROH/NAME.gel (Hoehen alle 10 m), daraus baut
werkzeuge/gelaende_bauen.gd die Netze.   Aufruf: gelaende_backen.py ROHORDNER [NAME ...]   (braucht scipy)"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

roh = sys.argv[1]
RASTER = 10.0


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
    l.speichern("mars", h, f * ao[..., None] ** .6)


def bauen_jupiter():
    """Wolkenmeer: weiche Ballen, von der Seite beleuchtet, in den Farben der Baender."""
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
    alb = np.array([.50, .235, .105]) * (1 - t) + np.array([.90, .80, .66]) * t
    alb += np.array([.16, .02, -.03]) * stufe(-grob, .8, 1.8)[..., None]
    durch = stufe(ball, -.5, 1.6)[..., None]
    f = alb * (li[..., None] * np.array([1.25, 1.05, .84]) * 1.05 + (.24 + .16 * durch) * ao[..., None] * np.array([1.0, .86, .82]))
    l.speichern("jupiter", h, f, 90)


for n in sys.argv[2:] or [k[6:] for k in list(globals()) if k.startswith("bauen_")]:
    globals()["bauen_" + n]()
