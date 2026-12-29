#!/usr/bin/env python3
"""Erzeugt alle 3D-Koerper des Spiels aus Formeln: Schiff, Cockpit, Station, Felsen, Ring, Kristall.
Ergebnis sind Rohdaten, die werkzeuge/netze_bauen.gd in Godot-Netze umwandelt.
Aufruf: netze_erzeugen.py ZIELORDNER [NAME ...]   (braucht numpy). Vorn ist -Z, oben +Y."""
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np

WEISS, GRAU, DUNKEL = (.66, .69, .74), (.34, .37, .42), (.105, .115, .14)
ORANGE, CYAN, GLAS = (.90, .30, .04), (.15, .75, 1.), (.02, .045, .08)


class Netz:
    """Dreiecke mit Farbe. Alpha der Farbe: 0 = matt, 0.5 = glaenzend, 1 = leuchtet selbst.
    Bei Schiffen wird glaenzendes WEISS zum Hauptlack (0.6) und ORANGE zum Zierlack (0.7), beide lassen sich im Spiel umfaerben."""
    def __init__(s, lack=False): s.p, s.f, s.lack = [], [], lack

    def dreieck(s, a, b, c, farbe, art=0.):
        if s.lack and art == .5 and farbe in (WEISS, ORANGE): farbe, art = (1., 1., 1.), .6 if farbe == WEISS else .7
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
    n = Netz(True)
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


def duese(n, x, y, z, r, tiefe=.35, licht=(.35, .75, 1.)):
    """Runde Schubduese mit gluehendem Inneren, Oeffnung nach hinten."""
    k = lambda q, zz: oval(q, q, y, zz, 14, 2., x)
    n.gitter([k(r * .82, z - tiefe * 1.6), k(r, z), k(r * .86, z + .02), k(r * .6, z - tiefe)], lambda i, j: DUNKEL if i else GRAU, .5)
    n.deckel(k(r * .6, z - tiefe), licht, 1.)


def albatros():
    """Realistischer Langstreckenkreuzer: Kapsel, Gittertraeger, Kugeltanks, Sonnensegel, eine grosse Duese."""
    n = Netz(True)
    q = [(-3.5, .16, .16, .05), (-3.35, .34, .34, .05), (-2.5, .78, .74, .05), (-1.7, .92, .88, .05), (-1.0, .92, .88, .05), (-.75, .70, .66, .05)]
    k = [oval(w, h, y, z, 16, 2.1) for z, w, h, y in q]
    n.gitter(k, lambda i, j: DUNKEL if i == 0 else ORANGE if i == 3 and j % 2 else WEISS, .5); n.deckel(k[0], DUNKEL, 0, um=True); n.deckel(k[-1], GRAU)
    ab = len(n.p)
    n.kasten((.34, .62, -2.35), (.42, .30, .50), GLAS, .5, (28, 14, -22), .05); n.kasten((.80, .36, -1.75), (.10, .34, .46), GLAS, .5, (0, 12, -14), .03)
    for y in (-.32, .42):                                                                                   # Gittertraeger
        n.rohr((.34, y, -.8), (.34, y, 2.3), .05, .05, GRAU, 6, .5)
        for i in range(5): n.rohr((.34, y, -.7 + i * .6), (.34, .42 if y < 0 else -.32, -.4 + i * .6), .025, .025, GRAU, 5)
    for z, r, fa in ((.05, .50, WEISS), (1.15, .56, WEISS)):                                                 # Kugeltanks
        kr = [[(.93 + r * np.sin(a) * np.cos(w), -.02 + r * np.cos(a), z + r * np.sin(a) * np.sin(w)) for w in np.arange(12) * np.pi / 6] for a in np.linspace(.02, np.pi - .02, 9)]
        n.gitter([l[::-1] for l in kr], lambda i, j: ORANGE if i == 3 or i == 4 else fa, .5)
    n.rohr((.3, .05, 1.7), (3.95, .05, 1.7), .06, .04, GRAU, 6, .5)                                          # Sonnensegel
    for i in range(3):
        x = 1.95 + i * .88
        n.kasten((x, .05, 1.7), (.80, .03, 1.9), (.02, .05, .16), .5)
        for g in (-.62, 0, .62): n.kasten((x, .075, 1.7 + g), (.80, .012, .03), GRAU)
    n.kasten((3.93, .05, 1.7), (.05, .06, 1.95), ORANGE, .5)
    n.kasten((.62, .60, 1.9), (.03, .75, 1.1), WEISS, .5, (0, 0, -40)); n.kasten((.62, -.55, 1.9), (.03, .75, 1.1), WEISS, .5, (0, 0, 40))
    n.rohr((1.05, -.62, -.9), (1.05, -.62, -2.6), .07, .05, DUNKEL, 8, .5); n.kasten((.92, -.5, -1.1), (.2, .16, .5), GRAU)
    n.spiegeln(ab)
    duese(n, 0, .05, 2.95, .62, .32)
    n.rohr((0, .05, 1.75), (0, .05, 2.4), .62, .50, WEISS, 14, .5, False)
    n.kasten((0, 1.02, -1.35), (.08, .10, .5), GRAU); n.rohr((0, 1.05, -1.2), (0, 1.55, -1.0), .02, .02, GRAU, 5); n.kasten((0, 1.6, -1.0), (.07, .07, .07), (1., .12, .06), 1.)
    return n


def libelle():
    """Wendiger Forscher: Glaskanzel vorn, schlanker Leib, vier schmale Fluegel, Sensorring."""
    n = Netz(True)
    k = [oval(w, h, y, z, 18, 2.) for z, w, h, y in [(-3.0, .03, .03, .02), (-2.85, .32, .30, .03), (-2.4, .60, .56, .06), (-1.8, .74, .70, .09), (-1.2, .70, .66, .10)]]
    n.gitter(k, lambda i, j: GLAS if j < 10 or i > 1 and j != 13 else WEISS, .5)
    l = [oval(w, h, y, z, 18, 2.2) for z, w, h, y in [(-1.2, .74, .70, .10), (-.95, .78, .74, .10), (-.3, .62, .58, .10), (.8, .38, .36, .10), (2.0, .26, .26, .12), (2.9, .22, .22, .14), (3.15, .14, .14, .14)]]
    n.gitter(l, lambda i, j: ORANGE if i == 0 or i == 4 else DUNKEL if j in (4, 13) else WEISS, .5); n.deckel(l[-1], DUNKEL)
    w = np.arange(33) * 2 * np.pi / 32                                                                      # Sensorring
    n.gitter([[(r * np.cos(t), r * np.sin(t) + .1, z) for t in w[:-1]] for r, z in ((1.16, -.55), (1.24, -.42), (1.16, -.29), (1.08, -.42), (1.16, -.55))][::-1], lambda i, j: CYAN if j % 8 == 0 else WEISS, .5)
    for t in (0.3, 2.84, 3.44, 5.98): n.rohr((.5 * np.cos(t), .5 * np.sin(t) + .1, -.42), (1.1 * np.cos(t), 1.1 * np.sin(t) + .1, -.42), .05, .04, GRAU, 6)
    ab = len(n.p)
    fa = lambda i, j: ORANGE if i == 4 else GRAU if j in (0, 5) else WEISS
    fluegel(n, [(.45, .32, -.2), (.40, .32, .75), (3.7, 1.35, .55), (3.7, 1.35, 1.0)], .06, fa, .5)
    fluegel(n, [(.35, -.05, .5), (.30, -.05, 1.5), (3.2, -.85, 1.6), (3.2, -.85, 2.0)], .06, fa, .5)
    n.rohr((3.7, 1.35, .3), (3.7, 1.35, 1.25), .07, .05, DUNKEL, 8, .5); n.kasten((3.7, 1.35, .22), (.07, .07, .16), CYAN, 1.)
    n.rohr((.62, -.42, .1), (.62, -.42, 1.6), .24, .20, WEISS, 12, .5); duese(n, .62, -.42, 1.95, .24, .12)
    n.rohr((.55, -.52, -1.4), (.55, -.52, -2.3), .06, .045, DUNKEL, 8, .5)
    n.kasten((.36, .42, 1.2), (.03, .03, 1.4), CYAN, 1.)
    n.spiegeln(ab)
    fluegel(n, [(0, .40, 1.9), (0, .34, 2.9), (0, 1.25, 2.7), (0, 1.25, 3.15)], .05, WEISS, .5, 3, 4)
    return n


def bueffel():
    """Robuster Frachter: Fuehrerhaus, Rahmen, Container, vier Duesen."""
    n = Netz(True)
    q = [(-3.1, .75, .42, -.18), (-2.8, 1.02, .66, -.05), (-2.1, 1.16, .92, .10), (-1.2, 1.20, .98, .12), (-1.0, 1.05, .82, .10)]
    k = [oval(w, h, y, z, 16, 4.5) for z, w, h, y in q]
    n.gitter(k, lambda i, j: DUNKEL if i == 0 else ORANGE if i == 3 else WEISS, .5); n.deckel(k[0], DUNKEL, 0, um=True); n.deckel(k[-1], GRAU)
    n.kasten((0, .58, -2.62), (1.55, .42, .10), GLAS, .5, (52, 0, 0)); n.kasten((0, -.42, -3.12), (1.5, .16, .10), GRAU)
    n.kasten((0, .05, .9), (1.0, .9, 3.9), GRAU, 0, fase=.12, teile=3); n.kasten((0, .55, .8), (.6, .16, 3.4), DUNKEL)
    ab = len(n.p)
    n.kasten((.62, -.44, -3.16), (.24, .14, .06), (1., .92, .7), 1.); n.kasten((1.12, .52, -2.0), (.06, .36, .70), GLAS, .5)
    for i, z in enumerate((-.25, 1.35)):                                                                    # Container
        n.kasten((1.62, .02, z), (1.5, 1.25, 1.48), WEISS if i else ORANGE, .5, fase=.07)
        for g in range(5): n.kasten((2.39, .02, z - .56 + g * .28), (.05, 1.05, .07), GRAU)
        for g in range(5): n.kasten((1.62, .66, z - .56 + g * .28), (1.3, .05, .07), GRAU)
        n.kasten((.86, .02, z), (.12, .5, .5), DUNKEL)
    n.kasten((1.05, .05, 2.55), (1.25, 1.5, .75), DUNKEL, 0, fase=.15); n.kasten((1.05, .05, 2.2), (1.35, 1.6, .16), WEISS, .5, fase=.15)
    for y in (-.40, .50): duese(n, 1.05, y, 3.15, .38, .16, (1., .62, .25))
    n.rohr((1.35, -.72, -1.2), (1.35, -.72, -2.7), .12, .10, DUNKEL, 8, .5); n.rohr((1.35, -.72, -2.7), (1.35, -.72, -2.95), .14, .14, GRAU, 8, .5)
    n.kasten((2.42, .70, -.95), (.05, .10, .10), (1., .55, .1), 1.)
    n.spiegeln(ab)
    n.rohr((0, 1.05, -1.4), (0, 1.35, -1.4), .05, .05, GRAU, 6); n.kasten((0, 1.42, -1.4), (.9, .12, .12), (1., .60, .15), 1.)
    return n


def falke():
    """Schneller Jaeger: flacher Keil, nach vorn gepfeilte Fluegel, zwei lange Triebwerke."""
    n = Netz(True)
    q = [(-4.1, .03, .02, -.12), (-3.4, .17, .08, -.10), (-2.4, .36, .15, -.05), (-1.2, .56, .23, .0), (0, .74, .28, .03), (1.2, .82, .28, .03), (2.3, .66, .22, .02)]
    k = [oval(w, h, y, z, 20, 1.6) for z, w, h, y in q]
    n.gitter(k, lambda i, j: DUNKEL if j in (4, 5) and i > 2 else ORANGE if i == 1 or j in (2, 7) and i > 1 else GRAU if j > 10 else WEISS, .5); n.deckel(k[-1], DUNKEL)
    ka = [oval(w, h, y, z, 12, 1.9) for z, w, h, y in [(-2.2, .02, .02, .08), (-1.8, .14, .11, .13), (-1.1, .22, .20, .20), (-.4, .20, .18, .26), (.4, .10, .08, .30), (.9, .02, .02, .30)]]
    n.gitter(ka, GLAS, .5)
    ab = len(n.p)
    fluegel(n, [(.55, 0, .3), (.55, 0, 2.2), (3.6, -.10, -1.1), (3.6, -.10, -.55)], .11, lambda i, j: ORANGE if i == 4 or j == 0 else WEISS, .5)
    fluegel(n, [(.3, -.04, -2.6), (.4, -.04, -2.0), (1.25, .10, -2.15), (1.25, .10, -1.85)], .035, ORANGE, .5, 2, 3)
    fluegel(n, [(.80, .22, 1.3), (.80, .22, 2.6), (1.75, 1.25, 2.6), (1.75, 1.25, 3.15)], .05, lambda i, j: ORANGE if i == 2 else WEISS, .5, 3, 4)
    t = [oval(w, w * .9, -.02, z, 14, 2.4, .98) for z, w in ((-.5, .20), (-.2, .32), (1.0, .37), (2.6, .33))]
    n.gitter(t, lambda i, j: DUNKEL if i in (0, 2) and j % 7 == 0 else WEISS, .5); n.deckel(t[0], (.02, .02, .03), 0, um=True)
    duese(n, .98, -.02, 3.0, .32, .16, (.65, .45, 1.))
    n.rohr((3.6, -.10, -.4), (3.6, -.10, -1.9), .09, .05, DUNKEL, 8, .5); n.kasten((3.6, -.10, -1.95), (.05, .05, .12), (1., .25, .15), 1.)
    n.kasten((.50, .20, .5), (.03, .03, 1.7), (1., .25, .12), 1.)
    n.spiegeln(ab)
    return n


COCKPITS = {'cockpit': (ORANGE, DUNKEL, GRAU, CYAN), 'cockpit_albatros': ((.62, .62, .58), (.20, .21, .22), (.46, .47, .47), (.4, 1., .5)), 'cockpit_libelle': ((.04, .55, .50), (.09, .12, .14), (.52, .56, .58), (.3, 1., .85)),
            'cockpit_bueffel': ((.75, .50, .05), (.13, .12, .10), (.30, .28, .24), (1., .6, .15)), 'cockpit_falke': ((.62, .05, .04), (.07, .07, .09), (.27, .27, .33), (1., .25, .2))}


def cockpit(art='cockpit'):
    """Sitzposition im Ursprung, Blick nach -Z. Nichts naeher als etwa 2.3, damit die Augen es bequem sehen."""
    n = Netz(); ZIER, PULT, RAHMEN, LAMPE = COCKPITS[art]
    kante = [(-3.9, -1.55, -3.1), (-2.9, -1.32, -3.9), (-1.5, -1.16, -4.4), (0, -1.10, -4.55), (1.5, -1.16, -4.4), (2.9, -1.32, -3.9), (3.9, -1.55, -3.1)]
    if art == 'cockpit_falke': kante = [(-3.9, -1.75, -2.9), (-2.9, -1.50, -3.8), (-1.5, -1.20, -4.4), (0, -1.0, -4.9), (1.5, -1.20, -4.4), (2.9, -1.50, -3.8), (3.9, -1.75, -2.9)]
    if art == 'cockpit_bueffel': kante = [(-3.9, -1.18, -3.3), (-2.9, -1.14, -4.2), (-1.5, -1.12, -4.4), (0, -1.12, -4.45), (1.5, -1.12, -4.4), (2.9, -1.14, -4.2), (3.9, -1.18, -3.3)]
    def fein(l):
        l = np.array(l, float); a = []
        for i in range(len(l) - 1): a += [l[i], (l[i] + l[i + 1]) / 2]
        return np.array(a + [l[-1]])
    v = fein(kante)
    lagen = [v + (0, -.95, -.55), v + (0, -.12, -.10), v, v + (0, .012, .05), v + (0, -.06, .16), v * (.93, 1, .9) + (0, -.42, .02), v * (.9, 1, .84) + (0, -1.35, .10), v * (.85, 1, .7) + (0, -1.6, .3)]
    fl = [PULT, PULT, ZIER, RAHMEN, tuple(c * .55 for c in PULT), PULT, PULT]
    n.gitter([l[::-1] for l in lagen], lambda i, j: fl[i], 0., ring=False)
    ab = len(n.p)
    def strebe(pts, b, d, fa):
        pts = [np.array(p, float) for p in pts]; k = []
        for i, p in enumerate(pts):
            r = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; r /= np.linalg.norm(r)
            a = np.array((0, 0, 1.)); s_ = np.cross(r, a); s_ /= np.linalg.norm(s_); t_ = np.cross(s_, r)
            k.append([p + s_ * x * b + t_ * y * d for x, y in ((1, .5), (.5, 1), (-.5, 1), (-1, .5), (-1, -.5), (-.5, -1), (.5, -1), (1, -.5))])
        n.gitter(k, fa)
    if art == 'cockpit':                    # Pionier: Kanzelstreben schraeg nach oben, oben ein Buegel
        strebe([(3.05, -1.6, -3.95), (3.0, -.7, -4.1), (2.82, .3, -4.2), (2.45, 1.25, -4.15), (1.85, 2.0, -3.95), (1.0, 2.45, -3.75), (0, 2.6, -3.65)], .085, .14, RAHMEN)
        strebe([(1.85, 2.0, -3.95), (2.7, 2.2, -2.9), (3.2, 2.3, -1.6)], .08, .12, RAHMEN)
        strebe([(4.4, -1.5, -2.6), (4.35, -.2, -2.7), (3.9, 1.2, -2.5), (3.2, 2.3, -1.6)], .10, .16, RAHMEN)
    elif art == 'cockpit_albatros':         # Raumkapsel: dicker heller Rahmen mit grossem Fenster und Handgriffen
        strebe([(2.95, -1.5, -4.0), (3.05, -.6, -4.05), (3.05, .75, -4.0), (2.75, 1.45, -3.95), (2.1, 1.85, -3.95), (0, 1.95, -3.95)], .20, .14, RAHMEN)
        strebe([(3.05, .1, -4.0), (4.6, .15, -2.9)], .14, .12, RAHMEN); strebe([(2.1, 1.85, -3.95), (2.8, 2.5, -2.6)], .12, .12, RAHMEN)
        for y in (-.35, .55): n.kasten((3.3, y, -3.55), (.10, .10, .10), PULT)
        n.rohr((3.28, -.38, -3.5), (3.28, .58, -3.5), .035, .035, (.75, .55, .05), 6)
        for i in range(4): n.kasten((.55 + i * .42, 2.02, -3.72), (.22, .10, .10), [ZIER, LAMPE, (1., .7, .2), PULT][i], 1. if i in (1, 2) else 0.)
    elif art == 'cockpit_libelle':          # Glaskugel: nur zwei hauchduenne Boegen
        strebe([(4.3, -1.6, -2.7), (4.35, -.4, -2.9), (3.9, .9, -3.0), (2.9, 1.95, -3.0), (1.5, 2.6, -2.95), (0, 2.8, -2.9)], .045, .06, RAHMEN)
        strebe([(2.05, -1.25, -4.2), (2.35, -.3, -4.5), (2.2, .9, -4.45), (1.6, 1.8, -4.1), (.9, 2.4, -3.6), (.6, 2.68, -3.0)], .028, .04, ZIER)
    elif art == 'cockpit_bueffel':          # Fuehrerhaus: steile Pfosten, Dachkonsole mit Lampen
        strebe([(2.75, -1.35, -4.3), (2.75, 1.7, -4.05)], .17, .20, RAHMEN); strebe([(4.4, -1.4, -2.9), (4.2, 1.8, -2.7)], .16, .2, RAHMEN)
        n.kasten((1.9, 1.98, -3.85), (4.0, .62, .55), PULT, 0, (12, 0, 0), .08); n.kasten((1.9, 1.63, -3.72), (4.0, .06, .10), ZIER, 0, (12, 0, 0))
        for i in range(5): n.kasten((.38 + i * .46, 1.86, -3.53), (.26, .12, .06), [LAMPE, (.9, .15, .05), (.2, .9, .4), LAMPE, CYAN][i] if i % 2 == 0 else GRAU, 1. if i % 2 == 0 else 0., (12, 0, 0))
        n.kasten((2.52, .35, -3.95), (.05, .9, .05), (.8, .75, .1))
    else:                                   # Falke: scharfe Rippen, die vorn zusammenlaufen
        strebe([(3.7, -1.75, -3.1), (3.15, -.5, -4.0), (2.2, .8, -4.5), (1.05, 1.8, -4.4), (0, 2.35, -4.1)], .06, .16, RAHMEN)
        strebe([(2.2, .8, -4.5), (3.4, 1.4, -3.2), (3.9, 1.9, -1.8)], .05, .12, RAHMEN)
        n.kasten((2.72, .02, -4.12), (.03, .9, .03), LAMPE, 1., (-28, 0, 39))
        n.kasten((.78, -1.07, -4.62), (1.3, .025, .04), LAMPE, 1., (0, -18, -7.6))
    y0 = {'cockpit_falke': -1.50, 'cockpit_bueffel': -1.05}.get(art, -1.34)
    n.kasten((3.35, y0, -3.15), (1.0, .10, .9), RAHMEN, 0., (0, 38, 4), .04)
    for i in range(3): n.kasten((3.02 + i * .22, y0 + .08, -3.35 + i * .14), (.09, .05, .09), [ZIER, LAMPE, (.2, .9, .4)][i], 1., (0, 38, 4))
    n.spiegeln(ab)
    if art == 'cockpit_falke': strebe([(0, 2.35, -4.1), (0, 2.75, -2.6)], .05, .10, RAHMEN)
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


def messstation():
    """Seismometer auf dem Mond: Dreibein, Kasten, Sonnenflaechen, Mast mit Lampe. Steht auf y = 0."""
    n = Netz()
    for t in (0.5, 2.6, 4.7): n.rohr((.5 * np.cos(t), .9, .5 * np.sin(t)), (1.9 * np.cos(t), 0, 1.9 * np.sin(t)), .07, .05, GRAU, 6); n.rohr((1.9 * np.cos(t), -.4, 1.9 * np.sin(t)), (1.9 * np.cos(t), .06, 1.9 * np.sin(t)), .3, .3, WEISS, 8)
    n.kasten((0, 1.3, 0), (1.5, .9, 1.5), (.62, .44, .12), .5, fase=.12); n.kasten((0, 1.8, 0), (1.2, .12, 1.2), WEISS)
    for s_ in (-1, 1): n.kasten((s_ * 2.1, 1.75, 0), (2.4, .06, 1.6), (.03, .06, .20), .5, (0, 0, s_ * 18)); n.kasten((s_ * 2.1, 1.71, 0), (2.5, .05, 1.7), GRAU, 0, (0, 0, s_ * 18))
    n.rohr((0, 1.8, 0), (0, 5.2, 0), .07, .04, GRAU, 6); n.kasten((0, 5.3, 0), (.3, .3, .3), (.2, 1., .5), 1.)
    n.rohr((.35, 1.8, .3), (.6, 2.6, .5), .04, .04, GRAU, 5); n.rohr((.6, 2.6, .5), (.8, 2.9, .75), .05, .5, WEISS, 12, enden=False)
    return n


def landestufe():
    """Altes Mondlandegeraet, eigener Entwurf: achteckiger Rumpf in Goldfolie, vier Beine."""
    n = Netz(); GOLD = (.70, .48, .12)
    n.rohr((0, 1.5, 0), (0, 3.0, 0), 2.1, 2.1, GOLD, 8, .5); n.rohr((0, 3.0, 0), (0, 3.15, 0), 1.9, 1.9, GRAU, 8); n.rohr((0, 1.5, 0), (0, .7, 0), .35, .75, DUNKEL, 12)
    for i in range(4):
        t = i * np.pi / 2 + np.pi / 4; c, s_ = np.cos(t), np.sin(t)
        n.rohr((1.9 * c, 2.7, 1.9 * s_), (3.6 * c, .15, 3.6 * s_), .10, .08, GOLD, 6, .5); n.rohr((1.7 * c, 1.6, 1.7 * s_), (3.0 * c, 1.0, 3.0 * s_), .06, .06, GRAU, 6)
        n.rohr((3.6 * c, 0, 3.6 * s_), (3.6 * c, .15, 3.6 * s_), .55, .45, GOLD, 10, .5)
    n.kasten((2.3, 1.6, 2.3), (.5, .05, 2.2), GRAU, 0, (0, 45, 0)); n.kasten((0, 3.5, .2), (1.4, .6, 1.1), WEISS, .5, (4, 20, 6), .1)
    n.rohr((3.9, 0, -1.2), (3.9, 2.6, -1.2), .035, .035, WEISS, 5); n.kasten((4.5, 2.2, -1.2), (1.2, .75, .03), (.70, .72, .78)); n.kasten((4.5, 2.2, -1.2), (1.22, .16, .04), ORANGE)
    return n


def rover():
    """Sechsraedriger Marsrover, eigener Entwurf."""
    n = Netz()
    n.kasten((0, 1.25, 0), (1.7, .5, 2.5), WEISS, .5, fase=.1); n.kasten((0, 1.55, .5), (2.3, .06, 1.8), (.03, .06, .20), .5); n.kasten((0, 1.25, 1.5), (.7, .6, .8), DUNKEL, 0, (25, 0, 0))
    for s_ in (-1, 1):
        n.rohr((s_ * 1.0, 1.1, .9), (s_ * 1.35, .5, -1.6), .06, .06, GRAU, 6); n.rohr((s_ * 1.0, 1.1, .3), (s_ * 1.35, .5, 1.5), .06, .06, GRAU, 6)
        for z in (-1.6, 0, 1.5): n.rohr((s_ * 1.15, .42, z), (s_ * 1.62, .42, z), .42, .42, DUNKEL, 12); n.rohr((s_ * 1.60, .42, z), (s_ * 1.66, .42, z), .2, .2, GRAU, 8)
    n.rohr((.5, 1.5, -.9), (.5, 2.9, -.9), .07, .06, GRAU, 6); n.kasten((.5, 3.0, -.95), (.75, .3, .3), WEISS, .5); n.rohr((.32, 3.0, -1.1), (.32, 3.0, -1.18), .1, .1, GLAS, 8, .5); n.rohr((.68, 3.0, -1.1), (.68, 3.0, -1.18), .1, .1, GLAS, 8, .5)
    n.rohr((-.5, 1.5, .9), (-.5, 2.2, 1.1), .03, .55, WEISS, 12, enden=False); n.kasten((0, 1.7, -.4), (.16, .16, .16), (.2, 1., .5), 1.)
    return n


def drohne():
    """Ausgerissene Frachtdrohne: Kugelleib mit vier Triebwerksgondeln."""
    n = Netz()
    k = [oval(w, h, 0, z, 14, 2.3) for z, w, h in [(-1.5, .1, .1), (-1.3, .6, .5), (-.4, 1.0, .8), (.6, 1.0, .8), (1.3, .6, .5), (1.4, .4, .35)]]
    n.gitter(k, lambda i, j: ORANGE if i == 2 else WEISS, .5); n.deckel(k[-1], DUNKEL)
    n.kasten((0, .15, -1.42), (.9, .18, .2), (1., .2, .1), 1.)
    ab = len(n.p)
    for y in (.75, -.75):
        n.rohr((.8, y * .4, 0), (1.9, y, .2), .10, .08, GRAU, 6); n.rohr((1.9, y, -.5), (1.9, y, .9), .34, .30, WEISS, 10, .5); n.rohr((1.9, y, .9), (1.9, y, .95), .24, .24, (.4, .8, 1.), 10, 1.)
    n.spiegeln(ab); n.kasten((0, -1.05, .1), (1.2, .7, 1.4), (.62, .44, .12), .5, fase=.08)
    return n


def kapsel():
    """Tauchkapsel an einem Ballon, der Ursprung liegt in der Kapsel."""
    n = Netz()
    kr = lambda r, y: [(r * np.cos(t), y, r * np.sin(t)) for t in np.arange(18) * np.pi / 9]
    pr = [(.05, 13.6), (1.6, 13.2), (2.9, 12.0), (3.5, 10.4), (3.2, 8.7), (2.1, 7.0), (1.0, 5.9), (.5, 5.5)]
    n.gitter([kr(r, y) for r, y in pr], lambda i, j: ORANGE if j % 6 < 2 else WEISS, .5)
    for t in (0, np.pi / 2, np.pi, 3 * np.pi / 2): n.rohr((.5 * np.cos(t), 5.5, .5 * np.sin(t)), (.8 * np.cos(t), 1.0, .8 * np.sin(t)), .03, .03, GRAU, 4)
    pr = [(.9, 1.0), (1.05, .5), (1.35, -.3), (1.2, -.7), (.5, -1.05), (.05, -1.1)]
    n.gitter([kr(r, y) for r, y in pr], lambda i, j: DUNKEL if i > 1 else WEISS, .5); n.deckel(kr(.9, 1.0)[::-1], GRAU)
    for t in (0, 2.1, 4.2): n.kasten((1.1 * np.cos(t), .45, 1.1 * np.sin(t)), (.25, .25, .25), (.2, 1., .6), 1.)
    return n


def bogen():
    """Natuerlicher Felsbogen, Oeffnung laengs z, Fuss auf y = 0, lichte Weite rund 52."""
    n = Netz(); r = np.random.default_rng(6); ph = r.uniform(0, 6.3, (6, 3)); k = []
    for i, t in enumerate(np.linspace(-.25, np.pi + .25, 26)):
        dick = 9 + 9 * abs(np.cos(t)) ** 2; ring_ = []
        for j in range(12):
            w = j * np.pi / 6; d = dick * (1 + sum(.10 * np.sin((i * .5 + w * m) * (1 + m * .4) + ph[m, 0]) for m in range(1, 5)))
            q = 35 + np.cos(w) * d * .8; ring_.append((q * np.cos(t), q * np.sin(t) * .92, np.sin(w) * d * 1.1))
        k.append(ring_)
    n.gitter(k, lambda i, j: (.62 + .16 * np.sin(i * 2.1 + j), ) * 3); n.weich = 60
    return n


def brocken():
    """Der lange Brocken im Guertel, Achse z. Dieselbe Formel steht in skripte/flug/guertel.gd, dicke()."""
    n = Netz(); lang, dick = 420, 52; k = []; r = np.random.default_rng(3); fl = r.uniform(.72, 1.12, (57, 20))
    for i, t in enumerate(np.linspace(-1, 1, 57)):
        z = np.sin(t * np.pi / 2) * lang; q = dick * np.sqrt(max(1 - (z / lang) ** 2, 0)) * (1 + .12 * np.sin(z * .021 + 1) + .07 * np.sin(z * .047)); ring_ = []
        for j in range(20):
            w = j * np.pi / 10; d = max(q * (1 + .10 * np.sin(2 * w + z * .012) + .05 * np.sin(3 * w - z * .02 + 1)), .05)
            ring_.append((d * np.cos(w), d * np.sin(w), z))
        k.append(ring_)
    n.gitter(k, lambda i, j: (fl[i % 57, j % 20],) * 3); n.weich = 60
    return n


def saeule():
    """Offener Zylinder fuer Lichtsaeulen und Wirbel: Radius 1, Hoehe 1, UV laeuft ringsum und nach oben."""
    n = Netz(); n.uv = []; m, h = 16, 8
    for i in range(h):
        for j in range(m):
            e = [(np.cos(a), y, np.sin(a)) for a, y in ((j / m * 2 * np.pi, i / h), ((j + 1) / m * 2 * np.pi, i / h), ((j + 1) / m * 2 * np.pi, (i + 1) / h), (j / m * 2 * np.pi, (i + 1) / h))]
            uv = [(j / m, i / h), ((j + 1) / m, i / h), ((j + 1) / m, (i + 1) / h), (j / m, (i + 1) / h)]
            for t in ((0, 2, 1), (0, 3, 2)): n.dreieck(*[e[x] for x in t], (1, 1, 1)); n.uv += [uv[x] for x in t]
    n.weich = 60
    return n


def kreis(r, y, k=24, ab=0.):
    return [(r * np.cos(t), y, r * np.sin(t)) for t in np.arange(k) * 2 * np.pi / k + ab]


def parasol():
    """Frachter mit riesigem Sonnenschild am Merkur. Der Schild (Radius 30) sitzt vorn bei -Z, der Rumpf dahinter im Schatten."""
    n = Netz(); w = np.arange(12) * np.pi / 6
    sch = [[(r * np.cos(t), r * np.sin(t), z) for t in w] for r, z in ((.1, -13), (10, -12.6), (20, -11.2), (30, -8.6))]
    n.gitter(sch, lambda i, j: (.20, .19, .20) if j % 2 else (.26, .24, .24)); n.gitter([[(x, y, z - .5) for x, y, z in r] for r in sch][::-1], (.95, .90, .80), .5)
    n.gitter([sch[-1], [(x, y, z - .5) for x, y, z in sch[-1]]], ORANGE)
    for t in w: n.rohr((3 * np.cos(t), 3 * np.sin(t), -6), (27 * np.cos(t), 27 * np.sin(t), -9.0), .35, .22, GRAU, 5)
    n.rohr((0, 0, -12.5), (0, 0, 14), 2.6, 2.6, WEISS, 12, .5)
    for z in (-3, 3, 9): n.rohr((0, 0, z), (0, 0, z + .8), 2.9, 2.9, ORANGE, 12)
    for i in range(6):
        t = i * np.pi / 3; c, s_ = np.cos(t), np.sin(t)
        n.rohr((5.2 * c, 5.2 * s_, -3), (5.2 * c, 5.2 * s_, 9), 1.9, 1.9, (.62, .44, .12) if i % 2 else WEISS, 10, .5); n.rohr((2 * c, 2 * s_, 3), (4 * c, 4 * s_, 3), .4, .4, GRAU, 5)
    for x, y in ((3.2, 3.2), (-3.2, 3.2), (3.2, -3.2), (-3.2, -3.2)): n.rohr((x, y, 9), (x, y, 15), .9, 1.5, DUNKEL, 12); n.rohr((x, y, 15.02), (x, y, 15.06), 1.2, 1.2, (1., .62, .25), 12, 1.)
    n.kasten((0, 0, 14.6), (2.4, 2.4, .8), DUNKEL, fase=.4); n.kasten((0, 0, 15.1), (1.4, .3, .1), (.3, 1., .6), 1.)
    return n


def heliumtank():
    """Kugeltank mit Haltering und Lampen, haengt an einem kleinen Schirm."""
    n = Netz(); k = [oval(w, w, 0, z, 16, 2.) for z, w in ((-1.7, .1), (-1.5, .8), (-.9, 1.42), (0, 1.7), (.9, 1.42), (1.5, .8), (1.7, .1))]
    n.gitter(k, lambda i, j: ORANGE if i in (2, 3) and j % 4 == 0 else WEISS, .5)
    n.gitter([kreis(r, y) for r, y in ((1.75, -.18), (2.0, -.18), (2.0, .18), (1.75, .18))][::-1], DUNKEL)
    for t in np.arange(6) * np.pi / 3: n.kasten((2.05 * np.cos(t), 0, 2.05 * np.sin(t)), (.3, .22, .3), (.25, 1., .6), 1.)
    pr = [(.1, 5.6), (1.3, 5.3), (2.3, 4.6), (2.7, 3.7)]; n.gitter([kreis(r, y, 16) for r, y in pr], lambda i, j: ORANGE if j % 4 < 2 else WEISS, .5); n.gitter([kreis(r, y - .05, 16) for r, y in pr][::-1], GRAU)
    for t in np.arange(4) * np.pi / 2: n.rohr((2.6 * np.cos(t), 3.7, 2.6 * np.sin(t)), (1.6 * np.cos(t), .6, 1.6 * np.sin(t)), .03, .03, GRAU, 4)
    return n


def ballonstadt():
    """Schwebende Stadt ueber der Venus: grosse Huelle, darunter Haeuser auf einer Scheibe und ein Andockring (Mitte = Ursprung, Oeffnung laengs Z)."""
    n = Netz(); r_ = np.random.default_rng(4); LICHT = (1., .82, .45)
    ob = lambda r, y, k=28: [(r * np.cos(t), y, r * np.sin(t)) for t in np.arange(k) * 2 * np.pi / k]
    pr = [(2, 104), (18, 101.5), (32, 94), (41, 83), (44, 71), (40, 60), (31, 52), (20, 47.5), (9, 46)]
    n.gitter([ob(r, y) for r, y in pr], lambda i, j: ORANGE if i in (3, 4) and j % 4 < 2 else (.80, .78, .72) if j % 2 else WEISS)
    for t in np.arange(12) * np.pi / 6: n.rohr((26 * np.cos(t), 50, 26 * np.sin(t)), (25 * np.cos(t), 30, 25 * np.sin(t)), .3, .3, GRAU, 5)
    n.gitter([ob(r, y) for r, y in ((.5, 31), (27, 31), (29, 29.5), (27, 27.5), (16, 24), (5, 20.5), (.5, 20))], lambda i, j: WEISS if i == 0 else ORANGE if i == 1 else GRAU if j % 2 else DUNKEL)
    for i in range(26):
        a, q = r_.uniform(0, 6.28), r_.uniform(4, 23); b, h = r_.uniform(2.2, 4.4), r_.uniform(3, 11) * (1 - q / 40); x, z = q * np.cos(a), q * np.sin(a)
        n.kasten((x, 31 + h / 2, z), (b, h, b), WEISS if i % 3 else GRAU)
        for s_ in (-1, 1):
            for y in np.arange(1., h - .4, 1.5): n.kasten((x, 31 + y, z + s_ * (b / 2 + .02)), (b * .7, .45, .06), LICHT, 1.); n.kasten((x + s_ * (b / 2 + .02), 31 + y, z), (.06, .45, b * .7), LICHT, 1.)
    w = np.arange(33) * 2 * np.pi / 32                                                          # Andockring
    n.gitter([[((13 + a) * np.cos(t), (13 + a) * np.sin(t), b) for a, b in ((0, -2), (2.2, -2), (2.2, 2), (0, 2))] for t in w][::-1], lambda i, j: ORANGE if i % 4 == 0 else WEISS)
    for t in w[:-1:2]: n.kasten((13.0 * np.cos(t), 13.0 * np.sin(t), 0), (.5, .5, 2.6), (.3, 1., .65), 1.)
    for x in (-7, 7): n.rohr((x, 13, 0), (x, 24, 0), .7, .7, GRAU, 7)
    return n


def relais():
    """Funkrelais am Uranus: Knoten mit drei Spiegeln, die den Funken weitergeben."""
    n = Netz(); n.rohr((0, -2.6, 0), (0, 2.6, 0), .55, .55, WEISS, 10, .5); n.rohr((0, -.5, 0), (0, .5, 0), .95, .95, (.62, .44, .12), 10, .5)
    for i in range(3):
        t = i * 2 * np.pi / 3; c, s_ = np.cos(t), np.sin(t); n.rohr((.8 * c, 0, .8 * s_), (4.2 * c, 0, 4.2 * s_), .13, .10, GRAU, 6)
        n.rohr((4.2 * c, 0, 4.2 * s_), (4.75 * c, 0, 4.75 * s_), .3, 1.7, WEISS, 14, .5, False); n.rohr((4.75 * c, 0, 4.75 * s_), (4.2 * c, 0, 4.2 * s_), 1.7, .3, GRAU, 14, .5, False)
        n.kasten((2.4 * c, .0, 2.4 * s_), (.35, .35, .35), CYAN, 1.)
    for y in (2.7, -2.7): n.kasten((0, y, 0), (.5, .4, .5), CYAN, 1.)
    return n


def tor(ecken):
    """Leuchtendes Tor mit ecken Kanten (32 = Kreis), lichte Weite rund 9, Oeffnung laengs Z."""
    n = Netz(); ab = {3: np.pi / 2, 4: np.pi / 4}.get(ecken, 0); R = {3: 17., 4: 14.}.get(ecken, 11.); f = 1 / np.cos(np.pi / ecken); k = []
    for i in range(ecken + 1):
        t = ab + i * 2 * np.pi / ecken; k.append([((R + a * f) * np.cos(t), (R + a * f) * np.sin(t), b) for a, b in ((.75, -.75), (.75, .75), (-.75, .75), (-.75, -.75))])
    n.gitter(k[::-1], (1., 1., 1.), 1.); n.weich = 0
    return n


def boje():
    """Wetterstation, die im Sturm des Neptun treibt."""
    n = Netz(); kr = lambda r, y: kreis(r, y, 16)
    n.gitter([kr(r, y) for r, y in ((.1, 2.4), (.9, 2.2), (1.4, 1.4), (1.5, .4), (1.2, -.6), (.5, -1.6), (.1, -1.9))], lambda i, j: ORANGE if i in (1, 4) else WEISS, .5)
    n.gitter([[((2.5 + .45 * np.cos(a)) * np.cos(t), .3 + .45 * np.sin(a), (2.5 + .45 * np.cos(a)) * np.sin(t)) for a in np.arange(8) * np.pi / 4] for t in np.arange(25) * 2 * np.pi / 24], lambda i, j: ORANGE if i % 6 < 3 else WEISS, .5)
    for t in np.arange(4) * np.pi / 2: n.rohr((1.3 * np.cos(t), .3, 1.3 * np.sin(t)), (2.2 * np.cos(t), .3, 2.2 * np.sin(t)), .1, .1, GRAU, 5)
    n.rohr((0, 2.3, 0), (0, 5.0, 0), .10, .06, GRAU, 6)
    for t in np.arange(3) * 2 * np.pi / 3: n.rohr((0, 4.3, 0), (1.0 * np.cos(t), 4.3, 1.0 * np.sin(t)), .04, .04, GRAU, 4); n.kasten((1.1 * np.cos(t), 4.3, 1.1 * np.sin(t)), (.35, .35, .35), WEISS)
    n.kasten((0, 5.1, 0), (.3, .3, .3), (1., .15, .08), 1.); n.rohr((0, -1.9, 0), (0, -4.2, 0), .06, .05, GRAU, 5); n.kasten((0, -4.4, 0), (.6, .6, .6), (.62, .44, .12), .5)
    return n


def leuchtfeuer():
    """Leuchtfeuer fuer den Pluto: Dreibein mit grosser Lampe. Steht auf y = 0."""
    n = Netz()
    for t in np.arange(3) * 2 * np.pi / 3: c, s_ = np.cos(t), np.sin(t); n.rohr((.5 * c, 2.0, .5 * s_), (2.2 * c, 0, 2.2 * s_), .14, .10, GRAU, 6); n.rohr((2.2 * c, -.3, 2.2 * s_), (2.2 * c, .1, 2.2 * s_), .45, .4, ORANGE, 8)
    n.rohr((0, 1.5, 0), (0, 2.6, 0), .8, .8, WEISS, 10, .5); n.rohr((0, 2.6, 0), (0, 2.8, 0), 1.1, 1.1, ORANGE, 10); n.rohr((0, 2.8, 0), (0, 4.6, 0), .75, .75, (1., .85, .5), 8, 1.); n.rohr((0, 4.6, 0), (0, 5.2, 0), 1.1, .2, WEISS, 10, .5)
    for t in np.arange(4) * np.pi / 2: n.rohr((.95 * np.cos(t), 2.7, .95 * np.sin(t)), (.95 * np.cos(t), 4.7, .95 * np.sin(t)), .06, .06, DUNKEL, 4)
    return n


def komet():
    """Kern des Kometen: zwei verwachsene Klumpen wie bei echten Kometen, groesster Radius rund 1."""
    r = np.random.default_rng(19); p, d = ikosaeder(4); h = np.zeros(len(p))
    for m, q in (((-.36, 0, 0), .62), ((.52, .10, .05), .44)):                                     # Strahl von der Mitte bis zum Rand beider Kugeln
        m = np.array(m); b = p @ m; c = m @ m - q * q; w = b * b - c; h = np.maximum(h, np.where(w > 0, b + np.sqrt(np.maximum(w, 0)), 0))
    for f, st in ((3., .05), (6., .03), (11., .016)):
        for _ in range(5): a = r.normal(size=3); a /= np.linalg.norm(a); h += st * .45 * np.sin(p @ a * f * 2.2 + r.uniform(0, 6.3))
    ton = np.full(len(p), .62)
    for _ in range(16):
        a = r.normal(size=3); a /= np.linalg.norm(a); w = np.arccos(np.clip(p @ a, -1, 1)) / r.uniform(.12, .34); h += np.where(w < 1, -.06 * (1 - w ** 2), .02 * np.exp(-((w - 1) * 6) ** 2)); ton += np.where(w < 1, -.16 * (1 - w), .25 * np.exp(-((w - 1) * 5) ** 2))
    q = p * h[:, None]; n = Netz(); n.weich = 60
    for a, b, c in d: t = float(np.clip(ton[[a, b, c]].mean(), .2, 1)); n.dreieck(q[a], q[b], q[c], (t, t, t))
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
    auftraege = [('schiff', schiff(), 1.6, .5), *[(c, cockpit(c), 1.8, .5) for c in COCKPITS], ('albatros', albatros(), 1.6, .5), ('libelle', libelle(), 1.6, .5), ('bueffel', bueffel(), 1.6, .5), ('falke', falke(), 1.6, .5), ('cockpit_schirme', cockpit_schirme(), 0, 1), ('station', station(), 14, .11),
                 ('fels_a', fels(5, 3, 7), .6, .55), ('fels_b', fels(8, 3, 9), .6, .55), ('fels_mittel', fels(21, 2, 5), .6, .55), ('fels_klein', fels(33, 1, 2), 0, .55), ('ring', ring(), 0, 1), ('eis_klein', fels(14, 0, 0, 4), 0, .55),
                 ('eisriese', fels(77, 3, 4, 13, (1.1, .9, 1.)), .5, .55), ('daphnis', fels(58, 3, 12, 3, (1.25, .82, .95)), .4, .55), ('sonde', sonde(), 1.2, .5), ('kristall', kristall(), 0, 1),
                 ('messstation', messstation(), 1.2, .5), ('landestufe', landestufe(), 1.6, .4), ('rover', rover(), 1., .5), ('drohne', drohne(), 1.2, .5), ('kapsel', kapsel(), 1.5, .3), ('bogen', bogen(), 22, .035), ('saeule', saeule(), 0, 1), ('brocken', brocken(), 0, .02),
                 ('parasol', parasol(), 9, .12), ('heliumtank', heliumtank(), 1.5, .4), ('ballonstadt', ballonstadt(), 14, .08), ('relais', relais(), 1.5, .4), ('tor_dreieck', tor(3), 0, 1), ('tor_viereck', tor(4), 0, 1), ('tor_kreis', tor(32), 0, 1),
                 ('boje', boje(), 1.5, .4), ('leuchtfeuer', leuchtfeuer(), 1.5, .4), ('komet', komet(), .4, .8)]
    auftraege = [a for a in auftraege if len(sys.argv) < 3 or a[0] in sys.argv[2:]]
    with ProcessPoolExecutor(4) as pool:
        for r in pool.map(fertig, *zip(*auftraege)): print(r)
