#!/usr/bin/env python3
"""Packt die Aufnahmen von "pruefung zielbilder" fuer die Zielliste: gross als grafik/ziele/NAME.webp, klein alle in grafik/ziele.webp.
Aufruf: zielbilder_packen.py ORDNER... (darin NAME.png); die Reihenfolge steht in der Ausgabe von pruefung (ZIELBILD NR NAME).
Nur das Sammelbild neu aus den fertigen grossen Bildern: zielbilder_packen.py --tafel LISTE (Textdatei mit solchen Zeilen).
"""
import glob
import os
import re
import sys

from PIL import Image

KLEIN = (192, 108)  # wie in skripte/flug/zielbild.gd


def packen(bilder):
    t = Image.new("RGB", (12 * KLEIN[0], -(-len(bilder) // 12) * KLEIN[1]))
    for i, b in enumerate(bilder):
        t.paste(b.resize(KLEIN, Image.LANCZOS), (i % 12 * KLEIN[0], i // 12 * KLEIN[1]))
    t.save("grafik/ziele.webp", quality=90, method=6)
    print(len(bilder), t.size)


if sys.argv[1:2] == ["--tafel"]:
    liste = sorted((int(a), b) for a, b in re.findall(r"ZIELBILD (\d+) (\S+)", open(sys.argv[2]).read()))
    packen([Image.open(f"grafik/ziele/{b}.webp").convert("RGB") for _, b in liste])
    sys.exit()

namen = {}
bilder = {}
for o in sys.argv[1:]:
    for z in re.findall(r"ZIELBILD (\d+) (\S+)", open(f"{o}/log.txt", errors="ignore").read()):
        namen[int(z[0])] = z[1]
    for p in glob.glob(f"{o}/*.png"):
        bilder[os.path.basename(p)[:-4]] = p
g = Image.open("grafik/galaxie.jpg").convert("RGB")
w, h = g.size
mw = Image.new("RGB", (w, w * 9 // 16))
mw.paste(g, (0, (mw.height - h) // 2))
os.makedirs("grafik/ziele", exist_ok=True)
n = len(namen)
assert sorted(namen) == list(range(n)), "Es fehlen Bilder"
tafel = []
for i in range(n):
    b = mw if namen[i] == "milchstrasse" else Image.open(bilder[namen[i]]).convert("RGB")
    b.resize((768, 432), Image.LANCZOS).save(f"grafik/ziele/{namen[i]}.webp", quality=84, method=6)
    tafel.append(b)
packen(tafel)
