#!/usr/bin/env python3
"""Rechnet Licht, Wolken, Stadtlichter und Meeresglanz fest in die Erdkarte hinein.

Die Sonne steht im Spiel still, darum muss der Grafikchip das nicht fuer jeden Bildpunkt
neu rechnen. Die Zahlen unten muessen zu skripte/flug/himmel.gd passen.
Aufruf: erde_backen.py ORDNER_MIT_ERDE_TAG_UND_ERDE_DATEN ZIEL.jpg
"""
import sys
import numpy as np
from PIL import Image

SONNE = np.array([-0.80, 0.46, -0.12])
ERDE = np.array([0.30, -0.46, -0.84])
WEIT, RADIUS, DREHUNG = 3200.0, 1650.0, 107.0
AUGE = np.array([0.0, 0.0, -200.0])  # mittlerer Standort waehrend des Flugs
STAERKE = 0.72  # Luft nach oben, im Shader wird durch diese Zahl geteilt


def um(achse, w):
    a = np.array(achse, float)
    a /= np.linalg.norm(a)
    k = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(w) * k + (1 - np.cos(w)) * k @ k


def weich(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bild(name):
    a = np.asarray(Image.open(sys.argv[1] + "/" + name).convert("RGB")).astype(np.float32) / 255
    return a


land = bild("erde_tag.png") ** 2.2
daten = bild("erde_daten.png")
h, b = land.shape[:2]
u, v = np.meshgrid((np.arange(b) + 0.5) / b * 2 * np.pi, (np.arange(h) + 0.5) / h * np.pi)
n = np.stack([np.sin(u) * np.sin(v), np.cos(v), np.cos(u) * np.sin(v)], 2)
lage = um((0.35, 0.1, 1.0), 0.55) @ um((0, 1, 0), np.radians(DREHUNG))
n = (n @ lage.T).astype(np.float32)
sonne = SONNE / np.linalg.norm(SONNE)
zu = AUGE - (ERDE / np.linalg.norm(ERDE) * WEIT + n * RADIUS)
zu /= np.linalg.norm(zu, axis=2, keepdims=True)
s = n @ sonne
w, nacht, meer = daten[..., 0] ** 1.7, daten[..., 1], daten[..., 2]
tag = weich(-0.06, 0.22, s)
halb = sonne + zu
halb /= np.linalg.norm(halb, axis=2, keepdims=True)
glanz = np.maximum((n * halb).sum(2), 0) ** 60 * meer * (1 - w)
t = weich(0.0, 0.35, s)[..., None]
licht = (np.array([1.25, 0.55, 0.25]) * (1 - t) + np.array([1.3, 1.25, 1.18]) * t) * (tag * (0.25 + 0.85 * np.maximum(s, 0)))[..., None]
f = (land * (1 - w[..., None]) + 0.92 * w[..., None]) * licht + np.array([1.0, 0.85, 0.6]) * (glanz * 0.55 * tag)[..., None]
f += np.array([1.0, 0.62, 0.26]) * (nacht * nacht * (1 - tag) * (1 - w * 0.75) * 1.5)[..., None] + np.array([0.004, 0.007, 0.014])
f = np.clip(f * STAERKE, 0, 1)
f = np.where(f <= 0.0031308, f * 12.92, 1.055 * f ** (1 / 2.4) - 0.055)
Image.fromarray((f * 255 + 0.5).astype(np.uint8)).save(sys.argv[2], quality=91)
