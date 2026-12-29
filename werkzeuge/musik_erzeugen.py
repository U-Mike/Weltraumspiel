#!/usr/bin/env python3
"""Erzeugt die Musikstuecke der Missionen rechnerisch (keine fremden Aufnahmen).
Aufruf: musik_erzeugen.py ZIELORDNER [NAME …]   (braucht numpy und ffmpeg)"""
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from klangbau import *


def huelle(l, an, aus_=3.0):
    a = t(l + 1.5); h = np.minimum(a / an, 1) ** 1.4 * np.where(a > l, np.exp(-(a - l) * aus_), 1)
    return a, h * np.minimum((l + 1.5 - a) / .2, 1)


def saturn():
    """Ruhig und weit, D-Dur mit erhoehter Quarte: 104 s."""
    D = 104; N = D * SR; T = 8.0
    akk = [[38, 50, 57, 62, 66, 69], [40, 52, 56, 62, 68, 71], [35, 47, 54, 62, 66, 69], [43, 50, 59, 62, 67, 74],
           [38, 50, 57, 62, 66, 73], [40, 52, 59, 64, 68, 71], [43, 55, 59, 62, 66, 71], [33, 45, 57, 61, 64, 69],
           [35, 47, 54, 59, 66, 74], [43, 55, 59, 62, 67, 74], [38, 50, 57, 62, 69, 78], [40, 52, 56, 64, 68, 76], [33, 45, 57, 62, 64, 69]]
    st, tf, gl, ho = (np.zeros((N, 2)) for _ in range(4))
    for i, k in enumerate(akk):
        kraft = [.55, .6, .6, .7, .7, .75, .8, .75, .95, 1.05, 1.15, 1.1, .8][i]
        a, h = huelle(T, 2.4, 1.3)
        for j, no in enumerate(k[1:]):
            for v, p in ((-.06, -.8), (.07, .8), (0., 0.)):
                dazu(st, saege(hz(no + v), a) * h * (1 + .10 * np.sin(2 * np.pi * (4.3 + .15 * j) * a + j)) * .10 * kraft, i * T, p)
        dazu(tf, (np.sin(2 * np.pi * hz(k[0]) * a) + .3 * np.sin(4 * np.pi * hz(k[0]) * a) + .10 * saege(hz(k[0]), a, 6)) * h * .5 * kraft, i * T)
        for q in range(16):                                          # Glaeserne Toene wie treibendes Eis
            if rng.random() < .42: continue
            no = k[1 + (q * 3 + i) % 5] + 24 - 12 * (q % 3 == 0); b = t(2.2)
            x = (np.sin(2 * np.pi * hz(no) * b) + .35 * np.sin(2 * np.pi * hz(no) * 2.76 * b) * np.exp(-b * 6)) * np.exp(-b * 2.6) * np.minimum(b / .005, 1)
            for e in range(4): dazu(gl, x * .085 * .5 ** e, i * T + q * .5 + e * .72, .85 if (q + e) % 2 else -.85)
    lied = [(24, 69, 3.6), (28, 74, 3.6), (32, 73, 2.6), (35, 69, 4.4), (40, 71, 3.6), (44, 76, 3.6), (48, 74, 5.5), (56, 73, 3), (59, 71, 1.6), (61, 69, 2.6),
            (64, 74, 3.6), (68, 78, 3.6), (72, 79, 3.6), (76, 74, 3.6), (80, 78, 3.6), (84, 81, 3.8), (88, 80, 3.6), (92, 76, 3.4), (96, 74, 3), (99.5, 73, 3.4)]
    for s0, no, l in lied:                                            # Hornlinie, spaeter eine Oktave tiefer verdoppelt
        a, h = huelle(l, .5)
        for o, w in ((0, .36), (-12, .30 if s0 >= 64 else .12)):
            f = hz(no - 12 + o)
            dazu(ho, sum(np.sin(2 * np.pi * f * n * a + .12 * np.sin(2 * np.pi * 4.8 * a) * np.minimum(a, 1)) * np.exp(-.55 * n) for n in range(1, 8)) * h * w, s0, -.2 if o == 0 else .25)
    sch = np.zeros((N, 2))
    for s0 in (64, 72, 80, 84, 88, 92):
        a = t(3.5); dazu(sch, (gleit(40 + 45 * np.exp(-a * 13)) * np.exp(-a * 1.6) + filt(rausch(3.5), 200) * np.exp(-a * 4) * 1.1) * .5, s0)
    tr = rundfilter(st, 1700) + tf + gl + rundfilter(ho, 1700) + sch
    schreib(sys.argv[1], 'musik_saturn', abmischen(tr, tr - tf * .8, .72, 1.05), .82, 4)


def spannung():
    """Eisriese: treibender Puls in d-Moll, 48 s."""
    D = 48; N = D * SR; S = D / 176                                     # 22 Takte zu 8 Achteln, rund 110 Schlaege je Minute
    folge = [38, 38, 34, 36, 38, 38, 41, 36, 34, 36, 38, 38, 38, 34, 41, 36, 43, 34, 36, 33, 38, 38]
    dur = {38: (50, 57, 62, 65), 34: (46, 53, 62, 65), 36: (48, 55, 60, 64), 41: (53, 57, 60, 65), 43: (50, 55, 58, 62), 33: (49, 57, 61, 64)}
    tief, st, sch, bl = (np.zeros((N, 2)) for _ in range(4))
    for t0, g in enumerate(folge):
        s0 = t0 * 8 * S; voll = .6 + .4 * (t0 >= 8)
        for q in range(8):
            a = t(.42); no = g + (12 if q in (3, 6) else 0); h = np.minimum(a / .006, 1) * np.exp(-a * (7 if q % 2 else 5))
            dazu(tief, saege(hz(no), a, 12) * h * (.55 if q % 4 == 0 else .38), s0 + q * S, -.15 if q % 2 else .15)
            if t0 >= 4:
                b = t(.25); dazu(st, saege(hz(dur[g][q % 4] + 12), b, 9) * np.minimum(b / .01, 1) * np.exp(-b * 13) * .16 * voll, s0 + q * S, .6 if q % 2 else -.6)
        a, h = huelle(8 * S, .7, 2.5)
        for j, no in enumerate(dur[g]): dazu(st, saege(hz(no), a) * h * .085 * voll, s0, (j - 1.5) * .5)
        for q, w in ((0, 1.), (3, .55), (6, .7)) if t0 % 4 < 3 else ((0, 1.), (2, .6), (4, .8), (5, .6), (6, .9), (7, .7)):
            a = t(.9); dazu(sch, (gleit(46 + 70 * np.exp(-a * 22)) * np.exp(-a * 5.5) + filt(rausch(.9), 420) * np.exp(-a * 14) * 1.3) * .62 * w, s0 + q * S)
        if t0 >= 8:
            for q in range(1, 8, 2): b = t(.12); dazu(sch, filt(rausch(.12), 9000, 4000) * np.exp(-b * 45) * .10, s0 + q * S, .4)
        if t0 in (8, 10, 12, 14, 16, 18, 19):
            a, h = huelle(6 * S, .08, 5); no = dur[g][3]
            for o in (0, -12): dazu(bl, sum(np.sin(2 * np.pi * hz(no + o) * n * a) * np.exp(-.42 * n) for n in range(1, 10)) * h * .30, s0, .2)
    tr = rundfilter(tief, 900) * 1.1 + rundfilter(st, 2200) + sch + rundfilter(bl, 2000)
    schreib(sys.argv[1], 'musik_spannung', abmischen(tr, rundfilter(st, 2200) + bl + sch * .25, .42, 2.0), .82, 4)


def mond():
    """Stille ueber den Kratern: einzelne Klaviertoene mit langem Hall, a-Moll und F-Dur, 88 s."""
    D = 88; N = D * SR; T = 8.0
    akk = [[33, 52, 57, 60, 64, 71], [29, 53, 57, 60, 64, 67], [36, 52, 55, 59, 64, 67], [31, 50, 55, 59, 62, 69], [33, 52, 57, 60, 64, 72], [29, 48, 53, 57, 60, 67],
           [38, 53, 57, 60, 65, 69], [40, 52, 56, 59, 64, 71], [29, 53, 57, 60, 65, 72], [31, 50, 55, 59, 62, 71], [33, 52, 57, 60, 64, 69]]
    st, tf, kl = (np.zeros((N, 2)) for _ in range(3))
    def anschlag(no, wann, laut, seite):
        b = t(4.5); f = hz(no)
        x = sum(np.sin(2 * np.pi * f * n * (1 + .0004 * n * n) * b) * np.exp(-b * (.7 + .55 * n)) / n ** 1.5 for n in range(1, 7)) * np.minimum(b / .004, 1)
        for e in range(5): dazu(kl, x * laut * .55 ** e, wann + e * .55, seite if e % 2 == 0 else -seite)
    for i, k in enumerate(akk):
        kraft = [.5, .55, .6, .65, .75, .8, .9, .95, 1., .85, .6][i]; a, h = huelle(T, 3., 1.2)
        for j, no in enumerate(k[1:5]):
            for v, p in ((-.05, -.7), (.06, .7)): dazu(st, saege(hz(no + v), a) * h * (1 + .08 * np.sin(2 * np.pi * (.21 + .04 * j) * a + j)) * .085 * kraft, i * T, p)
        dazu(tf, (np.sin(2 * np.pi * hz(k[0]) * a) + .25 * np.sin(4 * np.pi * hz(k[0]) * a)) * h * .5 * kraft, i * T)
        for q, (j, o) in enumerate([(5, 12), (3, 12), (4, 12), (2, 12), (5, 0), (4, 12), (3, 24)]):
            if (q + i) % 5 == 4 and i % 3: continue
            anschlag(k[j] + o, i * T + [0, 1.5, 2.5, 4., 5., 6., 7.][q], .16 * (.8 + .4 * kraft), .5 if q % 2 else -.5)
    tr = rundfilter(st, 1300) + tf + kl
    schreib(sys.argv[1], 'musik_mond', abmischen(tr, tr - tf * .8, .80, 1.2), .82, 3)


def mars():
    """Canyonflug: ruhiger Trommelpuls, gezupfte Saiten, orientalisch gefaerbtes e, 80 s."""
    D = 80; N = D * SR; S = .3125                                       # 32 Takte zu 8 Achteln, 96 Schlaege je Minute
    folge = [28, 28, 29, 28, 28, 28, 33, 31, 28, 29, 26, 28, 33, 31, 29, 28, 28, 29, 33, 35, 28, 29, 26, 28, 33, 31, 29, 29, 28, 28, 28, 28]
    dur = {28: (52, 59, 64, 68), 29: (53, 57, 60, 65), 33: (57, 60, 64, 69), 31: (55, 59, 62, 67), 26: (50, 57, 62, 65), 35: (54, 59, 63, 66)}
    tf, st, zu, tr_, fl = (np.zeros((N, 2)) for _ in range(5))
    muster = [0, 2, 1, 3, 2, 1, 3, 2]
    for t0, g in enumerate(folge):
        s0 = t0 * 8 * S; voll = [.55, .8, 1., .8][t0 // 8]; a, h = huelle(8 * S, .5, 2.)
        dazu(tf, (np.sin(2 * np.pi * hz(g + 12) * a) + .22 * saege(hz(g), a, 8)) * h * .42, s0)
        for j, no in enumerate(dur[g]): dazu(st, saege(hz(no) * (1 + .002 * (-1) ** j), a) * h * .075 * voll, s0, (j - 1.5) * .5)
        for q in range(8):
            if t0 < 2 or (t0 >= 28 and q % 2): continue
            b = t(1.1); f = hz(dur[g][muster[q]] + 12)
            x = sum(np.sin(2 * np.pi * f * n * b) * np.exp(-b * (3.2 + 1.6 * n)) / n for n in range(1, 8)) * np.minimum(b / .003, 1)
            for e in range(3): dazu(zu, x * .15 * voll * .42 ** e, s0 + q * S + e * S * 1.5, .6 if (q + e) % 2 else -.6)
        for q, w in ((0, 1.), (3, .5), (4, .7), (6, .45), (7, .35)):
            if t0 < 4: continue
            b = t(.8); dazu(tr_, (gleit(58 + 60 * np.exp(-b * 24)) * np.exp(-b * 6.5) + filt(rausch(.8), 700) * np.exp(-b * 22) * .8) * .5 * w * voll, s0 + q * S, -.2 if q % 2 else .15)
        if t0 >= 8:
            for q in range(8): b = t(.09); dazu(tr_, filt(rausch(.09), 8000, 3500) * np.exp(-b * 50) * (.09 if q % 2 else .045), s0 + q * S, .45)
    lied = [(8, 76, 5), (10, 77, 2), (11, 76, 2), (12, 72, 3), (13, 74, 2.5), (14, 72, 2), (15, 71, 3), (18, 76, 3), (19, 78, 2.5), (20, 80, 5), (22, 81, 2), (23, 80, 3), (24, 76, 3), (25, 74, 2.5), (26, 72, 2.5), (27, 77, 2.5), (28, 76, 6)]
    for takt, no, l in lied:                                            # Floetenstimme mit Luft
        a, h = huelle(l, .18, 3.); f = hz(no)
        x = np.sin(2 * np.pi * f * a + .10 * np.sin(2 * np.pi * 5.2 * a) * np.minimum(a / 1.2, 1) * 3) + .28 * np.sin(4 * np.pi * f * a) + .08 * np.sin(6 * np.pi * f * a)
        dazu(fl, (x * .20 + filt(rausch(l + 1.5), 3000, 1200)[:len(a)] * .05) * h, takt * 8 * S, .1)
    tr = tf + rundfilter(st, 1500) + zu + tr_ + fl
    schreib(sys.argv[1], 'musik_mars', abmischen(tr, rundfilter(st, 1500) + zu + fl * 1.3, .55, 1.4), .82, 3)


def jupiter():
    """Im Riesen: tiefer Chor aus verstimmten Stimmen, langsames Atmen, 90 s."""
    D = 90; N = D * SR; T = 10.0
    akk = [[24, 48, 55, 60, 63, 67], [20, 48, 56, 60, 63, 72], [27, 46, 55, 58, 63, 70], [22, 46, 53, 58, 62, 65], [24, 48, 55, 60, 65, 72], [20, 48, 56, 60, 63, 68], [29, 53, 56, 60, 65, 72], [31, 50, 55, 59, 62, 67], [24, 48, 55, 60, 63, 67]]
    ch, tf, wi, gl = (np.zeros((N, 2)) for _ in range(4))
    for i, k in enumerate(akk):
        kraft = [.6, .7, .8, .85, .95, 1., 1.1, 1., .7][i]; a, h = huelle(T, 3.4, 1.)
        for j, no in enumerate(k[1:]):
            for v, p in ((-.09, -.8), (.08, .8), (-.02, .2)):              # Vokal "o": Obertoene um 450 und 900 Hz betont
                f = hz(no + v); w = 2 * np.pi * f * a + .16 * np.sin(2 * np.pi * (4.6 + .2 * j) * a + j)
                dazu(ch, sum(np.sin(n * w) * (np.exp(-((n * f - 450) / 260) ** 2) + .45 * np.exp(-((n * f - 900) / 200) ** 2) + .05) / (1 + .15 * n) for n in range(1, 9)) * h * .075 * kraft, i * T, p)
        dazu(tf, (np.sin(2 * np.pi * hz(k[0] + 12) * a) + .35 * np.sin(2 * np.pi * hz(k[0]) * a)) * h * (1 + .25 * np.sin(2 * np.pi * .4 * a)) * .50 * kraft, i * T)
        b = t(T); dazu(wi, filt(rausch(T), 900, 180) * np.sin(np.pi * b / T) ** 2 * .22, i * T, -.5 if i % 2 else .5)
        for q in (0, 5): c = t(5.); no = k[2 + (i + q) % 3] + 24; dazu(gl, (np.sin(2 * np.pi * hz(no) * c) + .4 * np.sin(2 * np.pi * hz(no) * 2.41 * c) * np.exp(-c * 2)) * np.exp(-c * 1.1) * np.minimum(c / .01, 1) * .09, i * T + q, .6 if q else -.6)
        c = t(3.8); dazu(tf, (gleit(34 + 40 * np.exp(-c * 10)) * np.exp(-c * 1.5)) * .5 * kraft, i * T)
    tr = rundfilter(ch, 1900) + tf + wi + gl
    schreib(sys.argv[1], 'musik_jupiter', abmischen(tr, rundfilter(ch, 1900) + gl * 1.5 + wi * .3, .75, 1.1), .82, 3)


def glut():
    """Merkur und Venus: flirrende Hitze, Puls aus tiefen Saiten, d-phrygisch, 84 s."""
    D = 84; N = D * SR; S = .35                                           # 30 Takte zu 8 Achteln
    folge = [26, 26, 27, 26, 26, 31, 27, 26, 34, 33, 31, 27, 26, 26, 27, 24, 26, 31, 34, 33, 31, 27, 24, 26, 27, 26, 27, 24, 26, 26]
    dur = {26: (50, 57, 62, 65), 27: (51, 55, 58, 63), 31: (50, 55, 58, 62), 34: (53, 58, 62, 65), 33: (52, 57, 61, 64), 24: (48, 55, 58, 64)}
    tf, st, fl, sch, ob = (np.zeros((N, 2)) for _ in range(5))
    for i, g in enumerate(folge):
        s0 = i * 8 * S; voll = [.6, .85, 1., .9, .65][min(i // 6, 4)]; a, h = huelle(8 * S, .6, 2.)
        for j, no in enumerate(dur[g]):
            for v, p in ((-.06, -.7), (.06, .7)): dazu(st, saege(hz(no + v), a) * h * .058 * voll, s0, p)
        for q in range(8):
            b = t(.55); f = hz(g + 12 + (7 if q in (3, 6) else 0)); x = saege(f, b, 10) * np.minimum(b / .008, 1) * np.exp(-b * (6 if q % 2 else 4.2))
            dazu(tf, x * (.50 if q % 4 == 0 else .30) * voll, s0 + q * S, -.2 if q % 2 else .2)
            c = t(1.4); no = dur[g][(q * 3 + i) % 4] + 24                                     # Flirren: gestrichenes Glas
            if (q + i) % 3: dazu(fl, np.sin(2 * np.pi * hz(no) * c + 1.4 * np.sin(2 * np.pi * 7.1 * c)) * np.sin(np.pi * np.minimum(c / 1.4, 1)) ** 2 * .055, s0 + q * S, .8 if q % 2 else -.8)
        for q, w in ((0, 1.), (4, .6), (7, .4)) if i % 4 < 3 else ((0, 1.), (3, .5), (4, .7), (6, .8), (7, .6)):
            if i < 3: continue
            b = t(1.); dazu(sch, (gleit(50 + 55 * np.exp(-b * 20)) * np.exp(-b * 5) + filt(rausch(1.), 500) * np.exp(-b * 16) * .9) * .5 * w * voll, s0 + q * S)
    lied = [(4, 74, 5), (6, 75, 3), (7, 74, 4), (8, 77, 3), (9, 76, 3), (10, 74, 3), (11, 70, 3), (12, 74, 5), (16, 81, 3), (17, 79, 3), (18, 77, 3), (19, 76, 3), (20, 74, 3), (21, 75, 3), (22, 72, 3), (23, 74, 6), (26, 75, 3), (27, 72, 3), (28, 74, 5)]
    for takt, no, l in lied:                                              # Oboe: viele ungerade Obertoene
        a, h = huelle(l, .22, 3.); f = hz(no)
        dazu(ob, sum(np.sin(2 * np.pi * f * n * a + .11 * n * np.sin(2 * np.pi * 5.1 * a) * np.minimum(a, 1)) * w for n, w in ((1, .5), (2, .55), (3, .6), (4, .22), (5, .2), (7, .08))) * h * .13, takt * 8 * S, -.1)
    tr = rundfilter(st, 1500) + rundfilter(tf, 1100) + fl + sch + rundfilter(ob, 3000)
    schreib(sys.argv[1], 'musik_glut', abmischen(tr, rundfilter(st, 1500) + fl * 1.4 + ob * 1.2, .55, 1.3), .82, 3)


def eis():
    """Enceladus und Uranus: Spieluhr aus Eis ueber weiten Flaechen, E-Dur und cis-Moll, 90 s."""
    D = 90; N = D * SR; T = 7.5
    akk = [[28, 52, 59, 64, 68, 71], [25, 49, 56, 61, 64, 68], [33, 52, 57, 61, 64, 73], [35, 51, 54, 59, 66, 71], [28, 52, 59, 63, 68, 71], [32, 51, 56, 59, 63, 68],
           [33, 49, 57, 61, 64, 71], [35, 54, 59, 63, 66, 69], [25, 49, 56, 61, 64, 71], [33, 52, 57, 61, 68, 73], [35, 54, 59, 63, 66, 71], [28, 52, 59, 64, 68, 76]]
    st, tf, uh, ch = (np.zeros((N, 2)) for _ in range(4)); reihe = [1, 3, 5, 4, 2, 5, 3, 4, 1, 5, 4, 3]
    for i, k in enumerate(akk):
        kraft = [.55, .6, .7, .75, .7, .8, .9, 1., 1., 1.05, .95, .7][i]; a, h = huelle(T, 2.6, 1.2)
        for j, no in enumerate(k[1:]):
            for v, p in ((-.05, -.8), (.06, .8)): dazu(st, saege(hz(no + v), a) * h * (1 + .12 * np.sin(2 * np.pi * (.18 + .05 * j) * a + j)) * .065 * kraft, i * T, p)
        dazu(tf, (np.sin(2 * np.pi * hz(k[0] + 12) * a) + .4 * np.sin(2 * np.pi * hz(k[0]) * a)) * h * .42 * kraft, i * T)
        for q in range(12):
            if (q * 5 + i * 3) % 7 == 0: continue
            b = t(2.4); f = hz(k[reihe[q]] + 24)
            x = (np.sin(2 * np.pi * f * b) + .30 * np.sin(2 * np.pi * f * 3.01 * b) * np.exp(-b * 9) + .12 * np.sin(2 * np.pi * f * 5.4 * b) * np.exp(-b * 18)) * np.exp(-b * 3.0) * np.minimum(b / .003, 1)
            for e in range(4): dazu(uh, x * .085 * .46 ** e * (1.2 if q == 0 else .85), i * T + q * T / 12 + e * .47, .7 if (q + e) % 2 else -.7)
        if i >= 3:                                                         # Stimmen aus der Ferne
            for no in (k[4], k[5]):
                f = hz(no); w = 2 * np.pi * f * a + .20 * np.sin(2 * np.pi * 4.9 * a)
                dazu(ch, sum(np.sin(n * w) * (np.exp(-((n * f - 620) / 300) ** 2) + .4 * np.exp(-((n * f - 1150) / 260) ** 2)) for n in range(1, 7)) * h * .085 * kraft, i * T, .3 if no == k[4] else -.3)
    tr = rundfilter(st, 1500) + tf + uh + rundfilter(ch, 2400)
    schreib(sys.argv[1], 'musik_eis', abmischen(tr, tr - tf * .8, .78, 1.2), .82, 3)


def neptun():
    """Sturm am Rand: rollende Sechserwellen, h-Moll, 79 s."""
    S = .20; TA = 12 * S; folge = [23, 23, 31, 33, 23, 26, 31, 30, 28, 28, 23, 33, 31, 33, 30, 30, 23, 26, 31, 33, 28, 31, 30, 30, 23, 23, 31, 33, 28, 30, 23, 23, 23]
    D = len(folge) * TA; N = int(D * SR)
    dur = {23: (47, 54, 59, 62, 66), 31: (43, 55, 59, 62, 67), 33: (45, 57, 61, 64, 69), 26: (50, 57, 62, 66, 69), 30: (42, 54, 58, 61, 66), 28: (40, 55, 59, 64, 67)}
    tf, we, st, ho, sch, wi = (np.zeros((N, 2)) for _ in range(6)); lauf = [0, 1, 2, 3, 4, 3, 2, 3, 4, 3, 2, 1]
    for i, g in enumerate(folge):
        s0 = i * TA; voll = [.55, .75, 1., 1.05, .7][min(i // 7, 4)]; a, h = huelle(TA, .4, 2.)
        dazu(tf, (np.sin(2 * np.pi * hz(g + 12) * a) + .3 * saege(hz(g + 12), a, 6)) * h * .40 * voll, s0)
        for j, no in enumerate(dur[g][1:]): dazu(st, saege(hz(no) * (1 + .0025 * (-1) ** j), a) * h * .075 * voll, s0, (j - 1.5) * .5)
        for q in range(12):
            b = t(.9); f = hz(dur[g][lauf[q]] + 12); x = sum(np.sin(2 * np.pi * f * n * b) * np.exp(-b * (3 + 1.3 * n)) / n ** 1.2 for n in range(1, 7)) * np.minimum(b / .004, 1)
            for e in range(2): dazu(we, x * .125 * voll * .4 ** e * (1.25 if q % 6 == 0 else .9), s0 + q * S + e * S * 3, (lauf[q] - 2) * .35 * (-1) ** e)
        for q, w in ((0, 1.), (6, .7)) if i % 4 < 3 else ((0, 1.), (4, .5), (6, .7), (9, .6), (10, .5), (11, .7)):
            if i < 4: continue
            b = t(1.2); dazu(sch, (gleit(42 + 60 * np.exp(-b * 18)) * np.exp(-b * 4.2) + filt(rausch(1.2), 380) * np.exp(-b * 9) * 1.2) * .5 * w * voll, s0 + q * S)
        if i % 4 == 0: b = t(TA * 4); dazu(wi, filt(rausch(TA * 4), 1600, 300) * np.sin(np.pi * b / (TA * 4)) ** 2 * .16, s0, -.6 if i % 8 else .6)
    lied = [(8, 71, 4), (10, 74, 4), (12, 71, 2), (13, 73, 2), (14, 78, 4), (16, 74, 2), (17, 78, 2), (18, 79, 2), (19, 81, 2), (20, 83, 2), (21, 79, 2), (22, 78, 4), (24, 74, 4), (26, 71, 2), (27, 73, 2), (28, 71, 2), (29, 70, 2), (30, 71, 5)]
    for takt, no, l in lied:
        a, h = huelle(l * TA * .5 + .8, .25, 3.)
        for o, w in ((-12, .30), (0, .16)): f = hz(no + o); dazu(ho, sum(np.sin(2 * np.pi * f * n * a + .1 * np.sin(2 * np.pi * 5 * a) * np.minimum(a, 1)) * np.exp(-.5 * n) for n in range(1, 9)) * h * w, takt * TA, .2 if o else -.15)
    tr = tf + rundfilter(st, 1700) + we + rundfilter(ho, 2000) + sch + wi
    schreib(sys.argv[1], 'musik_neptun', abmischen(tr, rundfilter(st, 1700) + we + ho + wi * .3, .60, 1.4), .82, 3)


def pluto():
    """Finale: beginnt einsam und waechst zu einem grossen, warmen Lied, G-Dur, 96 s."""
    D = 96; N = D * SR; T = 6.0
    akk = [[31, 50, 55, 59, 62, 66], [28, 52, 55, 59, 64, 67], [24, 48, 55, 60, 64, 67], [26, 50, 54, 57, 62, 69], [31, 50, 55, 59, 62, 71], [35, 54, 59, 62, 66, 71], [24, 48, 55, 60, 64, 71], [26, 50, 57, 62, 66, 69],
           [28, 52, 55, 59, 64, 71], [24, 48, 55, 60, 64, 72], [31, 50, 55, 59, 67, 74], [26, 50, 57, 62, 66, 74], [28, 52, 59, 64, 67, 76], [24, 52, 55, 60, 67, 76], [26, 50, 57, 62, 66, 74], [31, 50, 55, 59, 62, 67]]
    st, tf, kl, ho, sch = (np.zeros((N, 2)) for _ in range(5))
    for i, k in enumerate(akk):
        kraft = .45 + .65 * min(i / 11, 1) - (.35 if i == 15 else 0); a, h = huelle(T, 1.8, 1.4)
        for j, no in enumerate(k[1:]):
            for v, p in ((-.06, -.8), (.06, .8), (0, 0)): dazu(st, saege(hz(no + v), a) * h * (1 + .08 * np.sin(2 * np.pi * (4.4 + .15 * j) * a + j)) * .062 * kraft, i * T, p)
        dazu(tf, (np.sin(2 * np.pi * hz(k[0] + 12) * a) + .3 * saege(hz(k[0] + 12), a, 5)) * h * .40 * kraft, i * T)
        for q, j in enumerate((1, 3, 5, 4, 2, 5, 3, 4)):
            b = t(3.); f = hz(k[j] + 12); x = sum(np.sin(2 * np.pi * f * n * (1 + .0004 * n * n) * b) * np.exp(-b * (.9 + .6 * n)) / n ** 1.5 for n in range(1, 7)) * np.minimum(b / .004, 1)
            for e in range(3): dazu(kl, x * .14 * .5 ** e, i * T + q * T / 8 + e * .56, .5 if (q + e) % 2 else -.5)
        if i >= 8:
            for q, w in ((0, 1.), (4, .6)): b = t(2.2); dazu(sch, (gleit(44 + 50 * np.exp(-b * 15)) * np.exp(-b * 2.4) + filt(rausch(2.2), 260) * np.exp(-b * 5)) * .5 * w, i * T + q * T / 8)
    lied = [(12, 74, 2.6), (15, 71, 2.6), (18, 72, 1.8), (20, 74, 1.4), (21.5, 76, 2), (24, 74, 4.5), (30, 78, 2.6), (33, 74, 2.6), (36, 76, 4), (42, 74, 4.5), (48, 79, 2.8), (51, 78, 1.4), (52.5, 76, 1.4), (54, 76, 2.8), (57, 72, 2.6), (60, 74, 4.5), (66, 74, 1.4), (67.5, 76, 1.4), (69, 78, 2.8),
            (72, 79, 2.8), (75, 83, 2.8), (78, 84, 2.8), (81, 81, 1.4), (82.5, 79, 1.4), (84, 78, 2.8), (87, 81, 2.6), (90, 79, 4.6)]
    for s0, no, l in lied:
        a, h = huelle(l, .30, 2.6)
        for o, w in ((-12, .30), (0, .06 + .16 * min(s0 / 72, 1))): f = hz(no + o); dazu(ho, sum(np.sin(2 * np.pi * f * n * a + .11 * np.sin(2 * np.pi * 4.9 * a) * np.minimum(a, 1)) * np.exp(-.55 * n) for n in range(1, 8)) * h * w, s0, -.2 if o else .2)
    tr = rundfilter(st, 1700) + tf + kl + rundfilter(ho, 1900) + sch
    schreib(sys.argv[1], 'musik_pluto', abmischen(tr, tr - tf * .8, .75, 1.2), .82, 4)


if __name__ == '__main__':
    alle = {'saturn': saturn, 'spannung': spannung, 'mond': mond, 'mars': mars, 'jupiter': jupiter, 'glut': glut, 'eis': eis, 'neptun': neptun, 'pluto': pluto}
    with ProcessPoolExecutor(2) as p:
        for f in [p.submit(alle[n]) for n in (sys.argv[2:] or alle)]: f.result()
