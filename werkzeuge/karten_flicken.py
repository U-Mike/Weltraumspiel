#!/usr/bin/env python3
"""Die Karten von Venus, Neptun und Mars entstehen aus einem einzigen Foto (planeten_backen.py). An dessen Rand ist die Karte
verwischt, und im freien Flug sieht man dort Streifen. Hier bekommen diese Baender Struktur aus einem scharfen Gebiet derselben Karte.
Einmal nach planeten_backen.py aufrufen: karten_flicken.py EINORDNER AUSORDNER
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ein, aus = sys.argv[1:3]
# Karte: [Bandmitte, halbe Breite, Verschiebung zum scharfen Gebiet] in Anteilen des Umfangs
BAENDER = {"venus": [(.25, .125, .22), (.752, .200, -.355)], "neptun": [(.25, .125, .5), (.755, .170, -.5)], "mars": [(.25, .075, .13), (.75, .075, -.13)]}
MITTEL = {"venus": .45, "neptun": .0, "mars": .8}  # wie viel von den groesseren Flecken mitkommt


def weich(b, s):
    return nd.gaussian_filter(b, (s, s, 0), mode=("nearest", "wrap", "nearest"))


for n, liste in BAENDER.items():
    b = np.asarray(Image.open(f"{ein}/{n}.jpg").convert("RGB")).astype(np.float32) / 255
    h, w, _ = b.shape
    u = (np.arange(w) + .5) / w
    for mitte, halb, weg in liste:
        d = np.abs((u - mitte + .5) % 1 - .5)
        maske = 1 - np.clip((d - halb * .62) / (halb * .38), 0, 1)
        maske = (maske * maske * (3 - 2 * maske))[None, :, None]
        links, rechts = int((mitte - halb) * w), int((mitte + halb) * w)
        tief = weich(b, w / 60)
        t = np.clip(((u - mitte + .5) % 1 - .5 + halb) / (2 * halb), 0, 1)[None, :, None]
        grund = tief[:, [links % w]] * (1 - t) + tief[:, [rechts % w]] * t
        quelle = np.roll(b, -int(weg * w), 1)
        neu = grund + (quelle - weich(quelle, w / 60)) + (weich(quelle, w / 60) - weich(quelle, w / 12)) * MITTEL[n]
        b = b * (1 - maske) + neu * maske
    Image.fromarray((np.clip(b, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{aus}/{n}.jpg", quality=90)
