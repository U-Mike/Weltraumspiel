#!/usr/bin/env python3
"""Packt Land, Meer, Wolken und Stadtlichter der Erde in eine einzige Karte.

Farbe = die Erde am Tag mit Wolken, Deckkraft = Lichter der Nachtseite (schon so abgestuft wie auf dem Bildschirm).
Tag und Nacht rechnet der Shader erde.gdshader, weil sich die Erde unter der Sonne dreht.
Aufruf: erde_backen.py ORDNER_MIT_ERDE_TAG_UND_ERDE_DATEN ZIEL.webp
"""
import os
import sys
import numpy as np
from PIL import Image


def bild(name):
    p = sys.argv[1] + "/" + name
    p = p if os.path.exists(p) else p.replace(".png", ".jpg")
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float32) / 255


land = bild("erde_tag.png") ** 2.2
daten = bild("erde_daten.png")
w, nacht = daten[..., 0] ** 1.7, daten[..., 1]
f = np.clip(land * (1 - w[..., None]) + 0.92 * w[..., None], 0, 1)
f = np.where(f <= 0.0031308, f * 12.92, 1.055 * f ** (1 / 2.4) - 0.055)
licht = nacht * np.sqrt(1 - w * 0.75)
aus = np.concatenate([f, np.where(licht < 0.03, 0, licht)[..., None]], 2)
Image.fromarray((aus * 255 + 0.5).astype(np.uint8), "RGBA").save(sys.argv[2], quality=86, alpha_quality=70, method=6, exact=True)
