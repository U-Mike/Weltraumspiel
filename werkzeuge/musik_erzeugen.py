#!/usr/bin/env python3
"""Erzeugt die Musikstuecke der Saturn-Mission rechnerisch (keine fremden Aufnahmen).
Aufruf: musik_erzeugen.py ZIELORDNER   (braucht numpy und ffmpeg)"""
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


if __name__ == '__main__':
    with ProcessPoolExecutor(2) as p:
        for f in [p.submit(saturn), p.submit(spannung)]: f.result()
