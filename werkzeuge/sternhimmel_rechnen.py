#!/usr/bin/env python3
"""Rechnet aus, wie der Sternenhimmel bei anderen Sternen aussieht. Je Stern aus skripte/flug/sterne.gd eine Datei sterne_NAME.bin
(Richtung, Groessenklasse unter Sirius, Farbe), daraus macht netze_bauen.gd die Netze.
Aufruf: python3 -I sternhimmel_rechnen.py hygdata_v41.csv skripte/flug/sterne.gd ZIELORDNER"""
import csv
import re
import sys

import numpy as np

ZAHL = 1500
LJ = 3.26156


def richtung(ra, de):
    ra, de = np.radians(ra), np.radians(de)
    return np.stack([np.cos(de) * np.cos(ra), np.sin(de), -np.cos(de) * np.sin(ra)], -1)


def farbe(ci):
    """Farbindex B-V -> Farbe, wie sie das Auge am Himmel sieht: fast weiss mit einem Hauch Blau oder Orange."""
    w = [-.3, 0, .4, .8, 1.2, 1.6, 2.0]
    f = np.array([(.66, .77, 1), (.80, .87, 1), (.97, .97, 1), (1, .93, .82), (1, .83, .64), (1, .72, .48), (1, .64, .38)])
    return np.stack([np.interp(ci, w, f[:, i]) for i in range(3)], -1)


p, absm, ci = [], [], []
for r in csv.DictReader(open(sys.argv[1])):
    d = float(r["dist"])
    if 0 < d < 90000: # 100000 = Entfernung unbekannt
        p.append(richtung(float(r["ra"]) * 15, float(r["dec"])) * d * LJ)
        absm.append(float(r["absmag"]))
        ci.append(float(r["ci"] or .7))
p, absm, ci = np.array(p), np.array(absm), np.array(ci)
eigene = re.findall(r'^\t"(\w+)": \["[^"]+", ([\d.]+), (-?[\d.]+), ([\d.]+), (-?[\d.]+), ([\d.]+), [\d.]+, "', open(sys.argv[2]).read(), re.M)
assert len(eigene) == 24, len(eigene)
# Die eigenen Sterne stehen genau dort, wo sie auch im Spiel stehen.
weg = np.zeros(len(p), bool)
neu = []
for n, ra, de, lj, m, t in eigene:
    e = richtung(float(ra), float(de))
    l = np.linalg.norm(p, axis=1)
    weg |= (p @ e / l > np.cos(np.radians(.1))) & (np.abs(l / float(lj) - 1) < .3)
    t = float(t)
    neu.append((n, e * float(lj), float(m) - 5 * np.log10(float(lj) / 10 / LJ), 4600 * 1 / t * 2 - .95 if t < 9000 else 0.))
print(weg.sum(), "Katalogsterne ersetzt")
p = np.concatenate([p[~weg], [x[1] for x in neu], [[0, 0, 0]]])
absm = np.concatenate([absm[~weg], [x[2] for x in neu], [4.83]])
ci = np.concatenate([ci[~weg], [x[3] for x in neu], [.65]])
for n, ort, _, _ in neu:
    v = p - ort
    l = np.linalg.norm(v, axis=1)
    m = absm + 5 * np.log10(np.maximum(l, 1e-6) / 10 / LJ)
    m[l < 1e-3] = 99
    o = np.argsort(m)[:ZAHL]
    np.concatenate([v[o] / l[o, None], m[o, None] + 1.44, farbe(ci[o])], 1).astype("<f4").tofile(f"{sys.argv[3]}/sterne_{n}.bin")
    print(f"{n:11s} hellster {m[o[0]]:.2f}, letzter {m[o[-1]]:.2f}, Sonne {m[-1]:.1f}")
