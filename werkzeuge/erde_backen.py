#!/usr/bin/env python3
"""Macht aus den NASA-Bildern der Erde zwei Karten: erde_orbit.webp und wolken.webp.

erde_orbit: Farbe = Land und Meer ohne Wolken, Deckkraft = Lichter der Nachtseite (schon so abgestuft wie auf dem Bildschirm).
wolken: wie dicht die Wolken sind. Getrennt, damit sie ueber das Land ziehen koennen.
Tag und Nacht rechnet der Shader erde.gdshader, weil sich die Erde unter der Sonne dreht.
Aufruf: erde_backen.py ORDNER_MIT_ERDE_TAG_UND_ERDE_DATEN ZIELORDNER
"""
import os
import sys
import numpy as np
from PIL import Image


def bild(name):
    p = sys.argv[1] + "/" + name
    p = p if os.path.exists(p) else p.replace(".png", ".jpg")
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float32) / 255


land = bild("erde_tag.png")
daten = bild("erde_daten.png")
w, nacht = daten[..., 0] ** 1.7, daten[..., 1]
aus = np.concatenate([land, np.where(nacht < 0.03, 0, nacht)[..., None]], 2)
Image.fromarray((aus * 255 + 0.5).astype(np.uint8), "RGBA").save(sys.argv[2] + "/erde_orbit.webp", quality=86, alpha_quality=70, method=6, exact=True)
# Der Shader mischt die Farben so, wie sie am Bildschirm stehen. Duenne Wolken muessen dafuer etwas dichter in der Karte stehen.
w = (0.92 * w) ** (1 / 2.2) / 0.963
k = Image.fromarray((np.clip(w, 0, 1) * 255 + 0.5).astype(np.uint8), "L").resize((2048, 1024), Image.LANCZOS)
k.save(sys.argv[2] + "/wolken.webp", quality=88, method=6)
