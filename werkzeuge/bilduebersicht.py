#!/usr/bin/env python3
"""Fasst Fotos zu einer Uebersicht zusammen und schreibt sie als Base64 ins Protokoll.

So lassen sich die Emulatorfotos auch ohne Zugriff auf die Artefakte ansehen.
Aufruf: bilduebersicht.py ORDNER
"""
import base64
import glob
import io
import os
import sys

from PIL import Image

B, H, SPALTEN = 640, 360, 3
dateien = sorted(glob.glob(sys.argv[1] + "/*.png"), key=lambda p: int(os.path.basename(p).split("_")[0]))
bilder = []
for d in dateien:
    try:
        bilder.append(Image.open(d).convert("RGB").resize((B, H), Image.LANCZOS))
    except OSError as fehler:
        print("Nicht lesbar:", d, fehler)
if bilder:
    blatt = Image.new("RGB", (B * SPALTEN, H * -(-len(bilder) // SPALTEN)))
    for i, b in enumerate(bilder):
        blatt.paste(b, (i % SPALTEN * B, i // SPALTEN * H))
    puffer = io.BytesIO()
    blatt.save(puffer, "JPEG", quality=72)
    print("BILD-ANFANG")
    print(base64.encodebytes(puffer.getvalue()).decode(), end="")
    print("BILD-ENDE")
