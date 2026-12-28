#!/usr/bin/env python3
"""Erzeugt alle 3D-Koerper des Spiels aus Formeln: Schiff, Cockpit, Station, Felsen, Ring, Kristall.
Ergebnis sind Rohdaten, die werkzeuge/netze_bauen.gd in Godot-Netze umwandelt.
Aufruf: netze_erzeugen.py ZIELORDNER   (braucht numpy). Vorn ist -Z, oben +Y."""
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np

WEISS, GRAU, DUNKEL = (.66, .69, .74), (.34, .37, .42), (.105, .115, .14)
ORANGE, CYAN, GLAS = (.90, .30, .04), (.15, .75, 1.), (.02, .045, .08)


class Netz:
    """Dreiecke mit Farbe. Alpha der Farbe: 0 = matt, 0.5 = glaenzend, 1 = leuchtet selbst."""
    def __init__(s): s.p, s.f = [], []

    def dreieck(s, a, b, c, farbe, art=0.):
        s.p.append((a, b, c)); s.f.append((*farbe, art))

    def gitter(s, punkte, farbe, art=0., ring=True):
        """punkte[i][j]: Verbindet benachbarte Reihen zu Vierecken."""
        q = np.asarray(punkte, float); n, m = q.shape[:2]
        for i in range(n - 1):
            for j in range(m if ring else m - 1):
                k = (j + 1) % m
                fa = farbe(i, j) if callable(farbe) else farbe
                a, b, c, d = q[i, j], q[i, k], q[i + 1, k], q[i + 1, j]
                s.dreieck(a, b, c, fa, art); s.dreieck(a, c, d, fa, art)

    def deckel(s, kreis, farbe, art=0., um=False):
        q = np.asarray(kreis, float); mi = q.mean(0)
        for j in range(len(q)):
            a, b = q[j], q[(j + 1) % len(q)]
            s.dreieck(mi, *((b, a) if um else (a, b)), farbe, art)

    def rohr(s, von, nach, r1, r2, farbe, n=12, art=0., enden=True, dreh=0.):
        von, nach = np.array(von, float), np.array(nach, float)
        z = nach - von; z /= np.linalg.norm(z)
        x = np.cross((0, 1, 0) if abs(z[1]) < .9 else (1, 0, 0), z); x /= np.linalg.norm(x); y = np.cross(z, x)
        w = np.arange(n) * 2 * np.pi / n + dreh
        k = [[o + (x * np.cos(t) + y * np.sin(t)) * r for t in w] for o, r in ((von, r1), (nach, r2))]
        s.gitter(k, farbe, art)
        if enden: s.deckel(k[0], farbe, art, um=True); s.deckel(k[1], farbe, art)

    def kasten(s, ort, gr, farbe, art=0., winkel=(0, 0, 0), fase=.0, teile=1):
        """Quader, auf Wunsch mit abgeschraegten Kanten laengs Z."""
        gx, gy, gz = np.array(gr) / 2; f = min(fase, gx * .9, gy * .9)
        pr = [(gx, gy - f), (gx - f, gy), (-gx + f, gy), (-gx, gy - f), (-gx, -gy + f), (-gx + f, -gy), (gx - f, -gy), (gx, -gy + f)] if f > 0 \
            else [(gx, gy), (-gx, gy), (-gx, -gy), (gx, -gy)]
        d = dreh(*winkel); o = np.array(ort, float)
        k = [[o + d @ np.array((x, y, z)) for x, y in pr] for z in np.linspace(-gz, gz, teile + 1)]
        s.gitter(k, farbe, art); s.deckel(k[0], farbe, art, um=True); s.deckel(k[-1], farbe, art)

    def spiegeln(s, ab=0):
        for (a, b, c), f in list(zip(s.p, s.f))[ab:]:
            m = lambda v: np.array(v) * (-1, 1, 1)
            s.p.append((m(a), m(c), m(b))); s.f.append(f)


def dreh(x, y, z):
    x, y, z = np.radians((x, y, z)); c, s = np.cos, np.sin
    rx = np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]]); ry = np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]])
    return ry @ rx @ np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]])


def oval(w, h, y, z, n=20, e=2.6, x=0.):
    t = np.arange(n) * 2 * np.pi / n
    p = lambda v: np.sign(v) * np.abs(v) ** (2 / e)
    return np.stack([x + p(np.cos(t)) * w, y + p(np.sin(t)) * h, np.full(n, z)], 1)


def fluegel(n, ecken, dicke, farbe, art=0., spalten=5, reihen=6):
    """ecken: Wurzel vorn, Wurzel hinten, Spitze vorn, Spitze hinten."""
    wv, wh, sv, sh = [np.array(e, float) for e in ecken]
    oben, unten = [], []
    quer = np.cross(sv - wv, wh - wv); quer /= np.linalg.norm(quer); quer *= np.sign(quer[1]) or 1
    for i in range(spalten + 1):
        u = i / spalten; v, h = wv + (sv - wv) * u, wh + (sh - wh) * u
        zeile_o, zeile_u = [], []
        for j in range(reihen + 1):
            t = j / reihen; d = dicke * (1 - .75 * u) * (np.sin(np.pi * t ** .7) ** .8 if 0 < t < 1 else 0)
            m = v + (h - v) * t; zeile_o.append(m + quer * d); zeile_u.append(m - quer * d)
        oben.append(zeile_o); unten.append(zeile_u)
    n.gitter(oben, farbe, art, ring=False)
    n.gitter([z[::-1] for z in unten], farbe, art, ring=False)
    n.gitter([[a, b] for a, b in zip(oben[-1], unten[-1])], farbe if not callable(farbe) else farbe(0, 0), art, ring=False)


def schiff():
    n = Netz()
    q = [(-3.7, .04, .03, -.10), (-3.3, .15, .08, -.09), (-2.6, .30, .17, -.05), (-1.8, .44, .27, 0), (-1., .57, .37, .04), (-.2, .68, .43, .07),
         (.6, .76, .45, .08), (1.4, .78, .42, .08), (2.1, .66, .36, .07), (2.6, .50, .28, .06)]
    def rumpf(i, j):
        if j in (4, 5): return DUNKEL if 3 <= i <= 8 else WEISS       # Rueckenlinie
        if i == 2: return ORANGE
        if 11 <= j <= 18: return GRAU                                   # Unterseite
        return WEISS
    k = [oval(w, h, y, z) for z, w, h, y in q]
    n.gitter(k, rumpf, .5); n.deckel(k[0], WEISS, .5, um=True); n.deckel(k[-1], DUNKEL)
    ka = [oval(w, h, y, z, 14, 2.1) for z, w, h, y in [(-2.05, .02, .02, .24), (-1.75, .17, .13, .27), (-1.3, .27, .23, .32), (-.7, .32, .27, .37), (-.1, .29, .22, .41), (.45, .18, .12, .45), (.9, .03, .02, .47)]]
    n.gitter(ka, GLAS, .5)
    n.kasten((0, .60, -.72), (.62, .045, .07), DUNKEL)
    ab = len(n.p)
    fa = lambda i, j: ORANGE if i == 3 else (DUNKEL if j == 0 else WEISS)
    fluegel(n, [(.6, .02, -.7), (.6, .02, 2.0), (3.5, -.32, 1.55), (3.5, -.32, 2.45)], .13, fa, .5)
    fluegel(n, [(3.42, -.34, 1.5), (3.42, -.34, 2.5), (3.85, .55, 2.25), (3.85, .55, 2.75)], .05, ORANGE, .5, 2, 3)    # Fluegelspitze
    fluegel(n, [(.30, -.03, -2.5), (.38, -.03, -1.75), (1.15, -.1, -1.9), (1.15, -.1, -1.6)], .045, GRAU, .5, 2, 3)     # Vorfluegel
    fluegel(n, [(.42, .38, 1.1), (.42, .33, 2.4), (.95, 1.35, 2.25), (.95, 1.35, 2.8)], .06, lambda i, j: ORANGE if i == 2 else WEISS, .5, 3, 4)
    m = [(.1, .33, .30), (.35, .43, .40), (1.1, .47, .45), (2.2, .43, .41), (2.75, .36, .35)]                              # Triebwerk
    t = [oval(w, h, -.02, z, 16, 2.3, 1.18) for z, w, h in m]
    n.gitter(t, lambda i, j: DUNKEL if i in (0, 3) else WEISS, .5)
    n.gitter([t[0], oval(.26, .23, -.02, .22, 16, 2.3, 1.18), oval(.2, .18, -.02, .6, 16, 2.3, 1.18)][::-1], DUNKEL)
    n.deckel(oval(.2, .18, -.02, .6, 16, 2.3, 1.18), (.02, .02, .03), 0., um=True)
    i1, i2 = oval(.30, .29, -.02, 2.72, 16, 2.1, 1.18), oval(.20, .19, -.02, 2.45, 16, 2.1, 1.18)
    n.gitter([t[-1], i1, i2], DUNKEL); n.deckel(i2, (.35, .75, 1.), 1.)
    n.rohr((2.15, -.33, 1.6), (2.15, -.33, -.1), .085, .07, DUNKEL, 8, .5); n.rohr((2.15, -.33, -.1), (2.15, -.33, -.75), .035, .03, GRAU, 6, .5)
    n.kasten((2.15, -.25, .95), (.1, .14, .7), GRAU)
    n.kasten((.80, .13, .75), (.03, .035, 1.5), CYAN, 1.)                                                                  # Lichtband
    n.kasten((3.62, .02, 2.62), (.05, .30, .03), (1., .12, .06), 1.)
    n.spiegeln(ab)
    for z in (.9, 1.35, 1.8): n.kasten((0, .50 - (z - .9) * .05, z), (.34, .05, .28), DUNKEL)
    return n


def cockpit():
    """Sitzposition im Ursprung, Blick nach -Z. Nichts naeher als etwa 2.3, damit die Augen es bequem sehen."""
    n = Netz()
    kante = [(-3.9, -1.55, -3.1), (-2.9, -1.32, -3.9), (-1.5, -1.16, -4.4), (0, -1.10, -4.55), (1.5, -1.16, -4.4), (2.9, -1.32, -3.9), (3.9, -1.55, -3.1)]
    def fein(l):
        l = np.array(l, float); a = []
        for i in range(len(l) - 1): a += [l[i], (l[i] + l[i + 1]) / 2]
        return np.array(a + [l[-1]])
    v = fein(kante)
    lagen = [v + (0, -.95, -.55), v + (0, -.12, -.10), v, v + (0, .012, .05), v + (0, -.06, .16), v * (.93, 1, .9) + (0, -.42, .02), v * (.9, 1, .84) + (0, -1.35, .10), v * (.85, 1, .7) + (0, -1.6, .3)]
    fl = [DUNKEL, DUNKEL, ORANGE, GRAU, (.06, .065, .08), DUNKEL, DUNKEL]
    n.gitter([l[::-1] for l in lagen], lambda i, j: fl[i], 0., ring=False)
    ab = len(n.p)
    # Kanzelstreben: vom Pult schraeg nach oben, oben ein Buegel.
    def strebe(pts, b, d, fa):
        pts = [np.array(p, float) for p in pts]; k = []
        for i, p in enumerate(pts):
            r = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; r /= np.linalg.norm(r)
            a = np.array((0, 0, 1.)); s_ = np.cross(r, a); s_ /= np.linalg.norm(s_); t_ = np.cross(s_, r)
            k.append([p + s_ * x * b + t_ * y * d for x, y in ((1, .5), (.5, 1), (-.5, 1), (-1, .5), (-1, -.5), (-.5, -1), (.5, -1), (1, -.5))])
        n.gitter(k, fa)
    strebe([(3.05, -1.6, -3.95), (3.0, -.7, -4.1), (2.82, .3, -4.2), (2.45, 1.25, -4.15), (1.85, 2.0, -3.95), (1.0, 2.45, -3.75), (0, 2.6, -3.65)], .085, .14, GRAU)
    strebe([(1.85, 2.0, -3.95), (2.7, 2.2, -2.9), (3.2, 2.3, -1.6)], .08, .12, GRAU)
    strebe([(4.4, -1.5, -2.6), (4.35, -.2, -2.7), (3.9, 1.2, -2.5), (3.2, 2.3, -1.6)], .10, .16, GRAU)
    n.kasten((3.35, -1.34, -3.15), (1.0, .10, .9), GRAU, 0., (0, 38, 4), .04)
    for i in range(3): n.kasten((3.02 + i * .22, -1.26, -3.35 + i * .14), (.09, .05, .09), [ORANGE, CYAN, (.2, .9, .4)][i], 1., (0, 38, 4))
    n.spiegeln(ab)
    return n


def cockpit_schirme():
    """Drei Anzeigen im Pult. UV laufen je Anzeige von 0 bis 1, die Farbe R sagt, welche es ist."""
    n = Netz(); n.uv = []
    for nr, (x, y, z, w, h, g) in enumerate([(-1.62, -1.46, -3.80, 1.30, .44, 16), (0, -1.43, -3.95, 1.45, .50, 0), (1.62, -1.46, -3.80, 1.30, .44, -16)]):
        d = dreh(-24, g, 0); e = [np.array((x, y, z)) + d @ np.array(p) for p in ((-w / 2, h / 2, 0), (w / 2, h / 2, 0), (w / 2, -h / 2, 0), (-w / 2, -h / 2, 0))]
        for t in ((0, 2, 1), (0, 3, 2)):
            n.dreieck(*[e[i] for i in t], (nr / 2, 0, 0)); n.uv += [((0, 0), (1, 0), (1, 1), (0, 1))[i] for i in t]
    return n


def station():
    """Raumstation. Durch die offene Mitte (Radius 6) startet das Schiff laengs Z."""
    n = Netz(); w6 = lambda r, z, k=12: [[r * np.cos(t), r * np.sin(t), z] for t in (np.arange(k) + .5) * 2 * np.pi / k]
    zz = np.linspace(-26, 26, 14)
    n.gitter([w6(8.2 if i % 2 else 7.7, z) for i, z in enumerate(zz)], lambda i, j: (WEISS if i % 4 else ORANGE) if j % 3 else GRAU)
    n.gitter([w6(6.6, z) for z in zz[::-1]], lambda i, j: DUNKEL if (i + j) % 2 else GRAU)
    for z, s_ in ((-26, 1), (26, -1)): n.gitter([w6(6.6, z), w6(8.2 if z > 0 else 7.7, z)][::s_], ORANGE)
    for i in range(12):                                                             # Lichtleisten im Starttunnel
        for t in (np.pi / 4, 3 * np.pi / 4, 5 * np.pi / 4, 7 * np.pi / 4):
            n.kasten((6.35 * np.cos(t), 6.35 * np.sin(t), -23 + i * 4.2), (.22, .22, 2.6), CYAN if i % 3 else (1., .75, .4), 1.)
    R, k = 34, 48                                                                   # Wohnring
    pr = [(-2.4, -1.6), (-1.4, -2.4), (1.4, -2.4), (2.4, -1.6), (2.4, 1.6), (1.4, 2.4), (-1.4, 2.4), (-2.4, 1.6)]
    ring = [[[(R + a) * np.cos(t), (R + a) * np.sin(t), b + 6] for a, b in pr] for t in np.arange(k + 1) * 2 * np.pi / k]
    n.gitter([r[::-1] for r in ring], lambda i, j: WEISS if i % 6 else ORANGE if i % 12 else GRAU)
    for i in range(k):                                                              # Fensterreihe
        if i % 6 == 0: continue
        for t in ((i + .3) * 2 * np.pi / k, (i + .7) * 2 * np.pi / k):
            for a in (-2.42, 2.42): n.kasten(((R + .1) * np.cos(t), (R + .1) * np.sin(t), 6 + a), (1.1, .5, .1), (1., .82, .5), 1., (0, 0, np.degrees(t) + 90))
    for i in range(4):
        t = i * np.pi / 2 + np.pi / 4; c, s_ = np.cos(t), np.sin(t)
        n.rohr((8 * c, 8 * s_, 6), (32 * c, 32 * s_, 6), 1.1, .9, GRAU, 8, 0, False)
        n.rohr((16 * c, 16 * s_, 6), (17.5 * c, 17.5 * s_, 6), 1.5, 1.5, ORANGE, 8)
    for s_ in (-1, 1):                                                              # Sonnensegel
        n.rohr((s_ * 8, 0, -17), (s_ * 58, 0, -17), .45, .35, GRAU, 6)
        for i in range(4):
            for o in (-1, 1):
                x = s_ * (17 + i * 11.5)
                n.kasten((x, o * 7.2, -17), (10, 12, .18), (.03, .07, .20), .5)
                for g in (-.25, .25): n.kasten((x, o * 7.2 + g * 12, -16.88), (10, .12, .06), GRAU)
                for g in (-.3, 0, .3): n.kasten((x + g * 10, o * 7.2, -16.88), (.12, 12, .06), GRAU)
    for t in (0, 2.1, 4.2):                                                          # Tanks und Antenne
        n.rohr((10 * np.cos(t), 10 * np.sin(t), 14), (10 * np.cos(t), 10 * np.sin(t), 23), 2, 2, WEISS, 10)
    n.rohr((0, 8, -8), (0, 20, -8), .25, .1, GRAU, 6); n.kasten((0, 20.2, -8), (.5, .5, .5), (1., .1, .05), 1.)
    return n


def ikosaeder(fein):
    t = (1 + 5 ** .5) / 2
    p = [np.array(v) / np.linalg.norm(v) for v in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    d = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(fein):
        m, neu = {}, []
        def mitte(a, b):
            k = (min(a, b), max(a, b))
            if k not in m: v = p[a] + p[b]; m[k] = len(p); p.append(v / np.linalg.norm(v))
            return m[k]
        for a, b, c in d:
            x, y, z = mitte(a, b), mitte(b, c), mitte(c, a); neu += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        d = neu
    return np.array(p), d


def fels(keim, fein, krater, schnitte=7, form=(1.12, .84, .95)):
    r = np.random.default_rng(keim); p, d = ikosaeder(fein)
    h = np.ones(len(p))
    for f, st in ((1.3, .20), (2.6, .10), (5., .05)):
        for _ in range(5):
            a = r.normal(size=3); a /= np.linalg.norm(a); h += st * .45 * np.sin(p @ a * f * 2.2 + r.uniform(0, 6.3))
    for _ in range(schnitte):                                                              # abgeschlagene Flaechen
        a = r.normal(size=3); a /= np.linalg.norm(a); g = r.uniform(.72, .92); c = p @ a
        h = np.where(c > .1, np.minimum(h, g / np.maximum(c, .1)), h)
    ton = np.full(len(p), .62)
    for _ in range(krater):
        a = r.normal(size=3); a /= np.linalg.norm(a); w = np.arccos(np.clip(p @ a, -1, 1)) / r.uniform(.25, .55)
        h += np.where(w < 1, -.13 * (1 - w ** 2), .05 * np.exp(-((w - 1) * 6) ** 2)); ton += np.where(w < 1, -.16 * (1 - w), .22 * np.exp(-((w - 1) * 5) ** 2))
    q = p * h[:, None] * np.array(form); n = Netz()
    for a, b, c in d:
        t = float(np.clip(ton[[a, b, c]].mean(), .2, 1)); n.dreieck(q[a], q[b], q[c], (t, t, t))
    n.weich = 60
    return n


def sonde():
    """Alte, stillgelegte Raumsonde (eigener Entwurf), leicht beschaedigt. Schuessel zeigt nach +Y."""
    n = Netz(); w = np.arange(20) * 2 * np.pi / 20
    pr = [(.05, .0), (.7, .08), (1.4, .34), (1.95, .72)]
    k = [[(r * np.cos(t), y + .9, r * np.sin(t)) for t in w] for r, y in pr]
    n.gitter(k[::-1], lambda i, j: GRAU if j % 5 == 0 else WEISS, .5); n.gitter([[(r * np.cos(t), y + .84, r * np.sin(t)) for t in w] for r, y in pr], DUNKEL)
    for t in (0, 2.09, 4.19): n.rohr((1.3 * np.cos(t), 1.2, 1.3 * np.sin(t)), (0, 2.3, 0), .03, .03, GRAU, 5)
    n.rohr((0, 2.2, 0), (0, 2.45, 0), .16, .10, WEISS, 8)
    n.rohr((0, -.9, 0), (0, .9, 0), .75, .75, (.58, .40, .10), 10, .5)
    n.rohr((0, -1.5, 0), (0, -.9, 0), .42, .30, DUNKEL, 10)
    n.rohr((0, 0, .7), (.4, -.2, 6.5), .05, .03, GRAU, 5); n.kasten((.4, -.2, 6.6), (.25, .25, .5), WEISS)
    n.rohr((.7, 0, 0), (3.2, -.7, -.6), .07, .07, GRAU, 6); n.rohr((3.0, -.65, -.5), (4.4, -1.05, -.9), .26, .26, DUNKEL, 8, .5)
    n.rohr((-.7, .2, 0), (-1.9, -.1, .2), .07, .05, GRAU, 6); n.kasten((-2.1, -.15, .2), (.5, .4, .7), (.62, .44, .12), .5, (20, 30, 10))
    n.kasten((0, -.3, -.85), (.5, .5, .35), WEISS, .5); n.rohr((0, -.3, -1.0), (0, -.3, -1.5), .14, .16, DUNKEL, 8)
    n.kasten((0, 2.52, 0), (.12, .12, .12), (1., .1, .05), 1.)
    return n


def ring():
    n = Netz(); k = []
    for t in np.arange(33) * 2 * np.pi / 32:
        k.append([[(9 + a) * np.cos(t), (9 + a) * np.sin(t), b] for a, b in ((.32, -.35), (.32, .35), (-.22, .5), (-.36, 0), (-.22, -.5))])
    n.gitter([x[::-1] for x in k][::-1], lambda i, j: ((i % 32) / 32, j / 5, 0), 1.); n.weich = 0
    return n


def kristall():
    n = Netz(); w = np.arange(6) * np.pi / 3
    k = [[.42 * np.cos(t), y, .42 * np.sin(t)] for y in (.25,) for t in w]; u = [[.42 * np.cos(t), -.25, .42 * np.sin(t)] for t in w]
    n.gitter([k, u][::-1], (.5, .5, .5))
    for i in range(6):
        j = (i + 1) % 6; n.dreieck((0, 1, 0), k[j], k[i], (.9, .9, .9)); n.dreieck((0, -1, 0), u[i], u[j], (.3, .3, .3))
    n.weich = 0
    return n


def verdeckung(p, nr, t, strahlen, weit):
    """Wie viel Himmel sieht jeder Punkt? Ergibt weiche Schatten in Ecken, einmal vorab gerechnet."""
    rng = np.random.default_rng(1); a, e1, e2 = t[:, 0], t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    i = np.arange(strahlen) + .5; z = np.sqrt(1 - i / strahlen); w = i * np.pi * (1 + 5 ** .5)
    lokal = np.stack([np.cos(w) * np.sqrt(1 - z * z), np.sin(w) * np.sqrt(1 - z * z), z], 1); aus = np.ones(len(p), np.float32)
    for v in range(len(p)):
        n = nr[v]; x = np.cross(n, (0, 1, 0) if abs(n[1]) < .9 else (1, 0, 0)); x /= np.linalg.norm(x); y = np.cross(n, x)
        d = lokal @ np.stack([x, y, n]); o = p[v] + n * weit * .003
        nah = np.linalg.norm(a - o, axis=1) < weit * 1.6
        A, E1, E2 = a[nah], e1[nah], e2[nah]
        if not len(A): continue
        h = np.cross(d[:, None], E2[None]); de = (h * E1).sum(-1); de = np.where(np.abs(de) < 1e-9, 1e-9, de)
        s = o - A; u = (h * s).sum(-1) / de; q = np.cross(s, E1); vv = (d @ q.T) / de; l = (E2 * q).sum(-1) / de
        tr = (u >= 0) & (vv >= 0) & (u + vv <= 1) & (l > 1e-4) & (l < weit)
        aus[v] = 1 - tr.any(1).mean()
    return aus


def fertig(name, n, weit, uvmass):
    t = np.array(n.p, np.float64); f = np.array(n.f, np.float32)
    kreuz = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); fl = np.linalg.norm(kreuz, axis=1); gut = fl > 1e-9
    t, f, kreuz, fl = t[gut], f[gut], kreuz[gut], fl[gut]; fn = kreuz / fl[:, None]
    p = t.reshape(-1, 3); sch = np.round(p, 4); _, ort = np.unique(sch, axis=0, return_inverse=True); ort = ort.reshape(-1)
    grenze = np.cos(np.radians(getattr(n, 'weich', 38))); norm = np.repeat(fn, 3, 0)
    if grenze < .9999:                                                              # flache Kanten glaetten, scharfe behalten
        nachbarn = {}
        for i, o in enumerate(ort): nachbarn.setdefault(o, []).append(i)
        for l in nachbarn.values():
            for i in l:
                m = [j for j in l if fn[j // 3] @ fn[i // 3] > grenze]; s = kreuz[[j // 3 for j in m]].sum(0); norm[i] = s / max(np.linalg.norm(s), 1e-12)
    farbe = np.repeat(f, 3, 0)
    achse = np.abs(np.repeat(fn, 3, 0)).argmax(1)
    uv = np.where((achse == 0)[:, None], p[:, [2, 1]], np.where((achse == 1)[:, None], p[:, [0, 2]], p[:, [0, 1]])) * uvmass
    if hasattr(n, 'uv'): uv = np.array(n.uv)
    alles = np.concatenate([p, norm, uv, farbe], 1); _, ei, um = np.unique(np.round(alles, 4), axis=0, return_index=True, return_inverse=True)
    a = alles[ei]; um = um.reshape(-1)
    if weit > 0:
        ao = verdeckung(a[:, :3], a[:, 3:6], t, 56, weit); m = a[:, 11] < .9; a[m, 8:11] *= (.22 + .78 * ao[m, None] ** 1.25)
    with open(f'{ziel}/{name}.bin', 'wb') as d:
        np.array([len(a), len(um)], '<i4').tofile(d); a.astype('<f4').tofile(d); um.astype('<i4').tofile(d)
    return f'{name}: {len(a)} Punkte, {len(um) // 3} Dreiecke'


ziel = sys.argv[1]
if __name__ == '__main__':
    auftraege = [('schiff', schiff(), 1.6, .5), ('cockpit', cockpit(), 1.8, .5), ('cockpit_schirme', cockpit_schirme(), 0, 1), ('station', station(), 14, .11),
                 ('fels_a', fels(5, 3, 7), .6, .55), ('fels_b', fels(8, 3, 9), .6, .55), ('fels_mittel', fels(21, 2, 5), .6, .55), ('fels_klein', fels(33, 1, 2), 0, .55), ('ring', ring(), 0, 1), ('eis_klein', fels(14, 0, 0, 4), 0, .55),
                 ('eisriese', fels(77, 3, 4, 13, (1.1, .9, 1.)), .5, .55), ('daphnis', fels(58, 3, 12, 3, (1.25, .82, .95)), .4, .55), ('sonde', sonde(), 1.2, .5), ('kristall', kristall(), 0, 1)]
    with ProcessPoolExecutor(4) as pool:
        for r in pool.map(fertig, *zip(*auftraege)): print(r)
