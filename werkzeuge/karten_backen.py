#!/usr/bin/env python3
"""Kleine Bilder von Erde und Saturn fuer die Karrierekarte. Dort leuchtet das Spiel sie selbst aus,
die grossen Karten im Flug haben Licht und Schatten schon fest eingerechnet.
Aufruf: karten_backen.py ORDNER GRAFIKORDNER   (tag.jpg, wolken.jpg wie in erde_backen.py)
"""
import sys

import numpy as np
from PIL import Image

q, z = sys.argv[1], sys.argv[2]
lade = lambda n, gr: np.asarray(Image.open(n).convert("RGB").resize(gr, Image.LANCZOS)).astype(np.float32) / 255
e, w = lade(f"{q}/tag.jpg", (1024, 512)), lade(f"{q}/wolken.jpg", (1024, 512)).mean(2, keepdims=True)
e = np.clip(e * 1.25, 0, 1)
e = e * (1 - w * .85) + w * .85
Image.fromarray((np.clip(e, 0, 1) * 255).astype(np.uint8)).save(f"{z}/karte_erde.jpg", quality=88)
s = np.asarray(Image.open(f"{z}/saturn.jpg").convert("RGB")).astype(np.float32) / 255
h = s.shape[0]
oben = s[:h // 2, 300:700]                                  # beleuchteter Teil der Nordhalbkugel
oben = oben / np.maximum(oben.mean((1, 2), keepdims=True), .05) * np.linspace(.50, .66, h // 2)[:, None, None]
b = np.concatenate([oben, oben[::-1] * .96])
b = np.concatenate([b, b[:, ::-1]], 1)
Image.fromarray((np.clip(b, 0, 1) * 255).astype(np.uint8)).resize((512, 256), Image.LANCZOS).save(f"{z}/karte_saturn.jpg", quality=90)
