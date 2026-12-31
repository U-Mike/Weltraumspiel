#!/usr/bin/env python3
"""Malt das Feste auf den drei Bildschirmen im Cockpit. R Linien, G Schrift, B Warnfarbe.  Aufruf: schirme_malen.py grafik/schirme.png"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
B, H, F = 540, 200, 2
bild = Image.new('RGB', (3 * B * F, H * F)); d = ImageDraw.Draw(bild); r = np.random.default_rng(7)
s = lambda g, fett=False: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf' % ('-Bold' if fett else ''), g * F)
L, S, W = (255, 0, 0), (0, 235, 0), (0, 0, 255)
def z(n, x, y): return ((n * B + x) * F, y * F)
def text(n, x, y, t, g=13, f=S, fett=False, an='lm'): d.text(z(n, x, y), t, font=s(g, fett), fill=f, anchor=an)
def linie(n, *p, f=L, w=1): d.line([z(n, *q) for q in p], fill=f, width=w * F)
for n, titel in enumerate(['SYSTEME', 'KURS', 'ANTRIEB']):
    for x, y, a, b in ((8, 8, 1, 1), (B - 8, 8, -1, 1), (8, H - 8, 1, -1), (B - 8, H - 8, -1, -1)): linie(n, (x + a * 18, y), (x, y), (x, y + b * 14), w=2)
    text(n, 18, 21, titel, 15, S, True); linie(n, (18, 34), (150, 34))
# links: Schiff von oben, Werte
c = 108
for p in ([(0, -48), (9, -26), (12, 6), (46, 30), (46, 38), (14, 30), (10, 44), (0, 40)],):
    for v in (1, -1): linie(0, *[(c + v * x, 108 + y) for x, y in p], w=2)
for x in (-7, 7): linie(0, (c + x, 146), (c + x, 153), f=W, w=3)
text(0, 216, 48, 'SCHILD', 14); text(0, 216, 120, 'IMPULS', 14)
for i, t in enumerate(['O2 21 %', '1013 hPa', '21 °C']): text(0, 216 + i * 100, 176, t, 13)
# Mitte: Kurskreis
m = B / 2
for q in (.80, .53, .27): e = q * H / 2; d.ellipse([*z(1, m - e, H / 2 - e), *z(1, m + e, H / 2 + e)], outline=L, width=F)
for i in range(36):
    a = np.radians(i * 10); u, v = np.sin(a), -np.cos(a); e = 80; k = 9 if i % 3 == 0 else 5; linie(1, (m + u * e, H / 2 + v * e), (m + u * (e + k), H / 2 + v * (e + k)))
linie(1, (m - 80, H / 2), (m + 80, H / 2)); linie(1, (m, H / 2 - 80), (m, H / 2 + 80))
text(1, m, 9, '000', 10, an='mm')
for i in range(7): linie(1, (B - 60 - (14 if i == 3 else 0), 52 + i * 18), (B - 36, 52 + i * 18)); text(1, B - 32, 52 + i * 18, str((3 - i) * 10), 9)
for i, t in enumerate(['LAGE  OK', 'FUNK  OK', 'NAVI  OK']): text(1, 20, 62 + i * 24, t, 13)
text(1, 20, 172, 'ZIEL', 13, W, True); d.ellipse([*z(1, 62, 167), *z(1, 72, 177)], fill=W)
# rechts: Tempo rund, Boost
for i in range(11):
    a = np.radians(-135 + i * 27); u, v = np.sin(a), -np.cos(a); x, y = .24 * B, .60 * H; linie(2, (x + u * 58, y + v * 58), (x + u * 66, y + v * 66), f=W if i > 8 else L, w=2)
text(2, .24 * B, 116, 'TEMPO', 14, S, True, 'mm'); text(2, .24 * B, 136, '%', 12, an='mm')
text(2, 297, 48, 'BOOST', 14)
q = 60 + np.cumsum(r.normal(0, 5, 41)); q = 128 + (q - q.mean()) * .7; linie(2, *[(297 + i * 5, float(np.clip(v, 104, 158))) for i, v in enumerate(q)], w=2)
linie(2, (297, 164), (502, 164)); linie(2, (297, 100), (297, 164)); text(2, 297, 180, 'REAKTOR 98 %', 13); text(2, 502, 180, 'STABIL', 13, W, an='rm')
bild.resize((3 * B, H), Image.LANCZOS).save(sys.argv[1], optimize=True)
