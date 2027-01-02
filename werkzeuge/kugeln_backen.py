#!/usr/bin/env python3
"""Kleine Karten aller Planeten und Monde in einem Bild: grafik/kugeln.webp fuer den Bildschirm "Umlaufbahnen" (umlaufkarte.gd, KARTEN).
4 Spalten, je Karte 256 x 128. Quellen sind die Karten in grafik/, es kommt nichts Neues dazu. Aufruf im Projektordner."""
from PIL import Image

B, H = 256, 128
# Name: Datei, dazu der Ton wie im Spiel (himmel.gd)
KARTEN = [("merkur", "merkur.jpg"), ("venus", "venus.jpg"), ("erde", None), ("mars", "mars.jpg"), ("jupiter", "jupiter.jpg"), ("saturn", "saturn.jpg"), ("uranus", "uranus.jpg"),
          ("neptun", "neptun.jpg"), ("pluto", "pluto.jpg"), ("mond", "mond.jpg"), ("phobos", "deimos.jpg"), ("deimos", "deimos.jpg"), ("io", "io.jpg"), ("europa", "europa.jpg"),
          ("ganymed", "ganymed.jpg"), ("kallisto", "kallisto.jpg"), ("enceladus", "enceladus.jpg"), ("titan", None), ("rhea", "rhea.jpg"), ("miranda", "miranda.jpg"), ("ariel", "ariel.jpg"),
          ("umbriel", "umbriel.jpg"), ("titania", "titania.jpg"), ("oberon", "oberon.jpg"), ("triton", "triton.jpg"), ("charon", "rhea.jpg"), ("fremd_fels", "fremd_fels.jpg"),
          ("fremd_wueste", "fremd_wueste.jpg"), ("fremd_glut", "fremd_glut.jpg"), ("fremd_meer", "fremd_meer.jpg"), ("fremd_eis", "fremd_eis.jpg"), ("fremd_gas", "fremd_gas.jpg")]

tafel = Image.new("RGB", (4 * B, 8 * H))
for i, (name, datei) in enumerate(KARTEN):
    if name == "erde":
        b = Image.open("grafik/erde_orbit.webp").convert("RGB").resize((B, H), Image.LANCZOS)
        w = Image.open("grafik/wolken.webp").convert("L").resize((B, H), Image.LANCZOS)
        b = Image.composite(Image.new("RGB", (B, H), (245, 247, 250)), b, w)
    elif name == "titan":
        b = Image.new("RGB", (1, 3))
        for y, f in enumerate([(158, 102, 41), (184, 120, 46), (148, 92, 33)]):
            b.putpixel((0, y), f)
        b = b.resize((B, H), Image.BICUBIC)
    else:
        b = Image.open("grafik/" + datei).convert("RGB").resize((B, H), Image.LANCZOS)
    tafel.paste(b, (i % 4 * B, i // 4 * H))
tafel.save("grafik/kugeln.webp", quality=88, method=6)
print(tafel.size)
