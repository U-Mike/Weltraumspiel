#!/usr/bin/env python3
"""Rechnet aus, wie der Sternenhimmel bei anderen Sternen aussieht. Je Stern aus skripte/flug/sterne.gd eine Datei sterne_NAME.bin
(Richtung, Groessenklasse unter Sirius, Farbe), daraus macht netze_bauen.gd die Netze.
Bei den fernen Nebeln und in der Mitte der Milchstrasse reicht der Katalog nicht: Dort kommen erfundene Sterne dazu, dicht an der Milchstrassenebene.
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
assert len(eigene) == 31, len(eigene)
WUNDER = ["helix", "orion", "ring", "krebs", "saeulen", "carina", "sgra"]
wunder = [x for x in eigene if x[0] in WUNDER]
eigene = [x for x in eigene if x[0] not in WUNDER]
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
pol = richtung(192.859, 27.128)
mitte = richtung(266.405, -28.936)


def erfunden(n, zahl, r):
    """Richtung, Groessenklasse, Farbindex. Viele schwache, wenige helle, zur Ebene hin dichter."""
    m = 6.3 + np.log10(np.maximum(r.random(zahl), 1e-5)) / .5
    if n == "sgra": # Mitten im Sternengedraenge: ringsum Sterne, meist alte rote, dazu junge blaue
        v = r.standard_normal((zahl, 3))
        v /= np.linalg.norm(v, axis=1, keepdims=True)
        v -= pol * (v @ pol)[:, None] * .45
        c = np.where(r.random(zahl) < .75, r.normal(1.25, .3, zahl), r.normal(-.1, .1, zahl))
        m = np.maximum(m - 2.8, -.6)
    else:
        l = r.random(zahl) * 2 * np.pi
        h = np.tan(np.radians(r.laplace(0, 11, zahl)))
        q = np.cross(pol, mitte)
        v = mitte * np.cos(l)[:, None] + q * np.sin(l)[:, None] + pol * h[:, None]
        c = r.normal(.7, .5, zahl)
        m = np.maximum(m, .8)
    return v / np.linalg.norm(v, axis=1, keepdims=True), m, c


for n, ort in [(x[0], x[1]) for x in neu] + [(x[0], richtung(float(x[1]), float(x[2])) * float(x[3])) for x in wunder]:
    v = p - ort
    l = np.linalg.norm(v, axis=1)
    m = absm + 5 * np.log10(np.maximum(l, 1e-6) / 10 / LJ)
    m[l < 1e-3] = 99
    v, c = v / np.maximum(l, 1e-6)[:, None], ci
    zahl = 0
    if n in WUNDER:
        zahl = max(0, ZAHL + (300 if n == "sgra" else 0) - int((m < 6.3).sum()))
        e = erfunden(n, zahl, np.random.default_rng(len(n) * 7 + 1))
        v, m, c = np.concatenate([v, e[0]]), np.concatenate([m, e[1]]), np.concatenate([ci, e[2]])
    o = np.argsort(m)[:ZAHL + (300 if n == "sgra" else 0)]
    np.concatenate([v[o], m[o, None] + 1.44, farbe(c[o])], 1).astype("<f4").tofile(f"{sys.argv[3]}/sterne_{n}.bin")
    print(f"{n:11s} hellster {m[o[0]]:.2f}, letzter {m[o[-1]]:.2f}, {zahl} erfunden")

# Vier ganz erfundene Himmel fuer die ausgedachten Sterne: im Balken, draussen in der Scheibe, am Rand und beim Blick von aussen.
for n in ["innen", "fern", "rand", "aussen"]:
    r = np.random.default_rng(len(n) * 31 + 4)
    if n == "aussen": # Fast nichts als Schwaerze: ein paar matte Punkte, jeder eine andere Galaxie
        zahl = 260
        v = r.standard_normal((zahl, 3))
        v, m, c = v / np.linalg.norm(v, axis=1, keepdims=True), r.uniform(3.4, 5.4, zahl), r.normal(.9, .3, zahl)
    elif n == "innen":
        v, m, c = erfunden("sgra", ZAHL + 200, r)
        m = np.maximum(m + .9, -.2)
    else:
        v, m, c = erfunden(n, ZAHL, r)
        if n == "rand": # Zur Mitte hin stehen viel mehr Sterne als nach draussen.
            weg = (v @ mitte < -.1) & (r.random(ZAHL) < .7)
            m = np.where(weg, m + 3, m)
    o = np.argsort(m)
    np.concatenate([v[o], m[o, None] + 1.44, farbe(c[o])], 1).astype("<f4").tofile(f"{sys.argv[3]}/sterne_{n}.bin")
