#!/usr/bin/env python3
"""Erzeugt die Planeten- und Mondkarten aus NASA-Bildern (Adressen in CREDITS.md).

Fuer Jupiter, Merkur und Pluto gibt es Weltkarten. Von Mars, Venus, Neptun, Io, Europa und Ganymed wird ein Foto der
ganzen Scheibe auf die Vorderseite der Kugel zurueckgerechnet, die Rueckseite ist gespiegelt. Im Spiel zeigt
darum immer die Seite mit u = 0.5 (im Netz -Z) zur Kamera.
Aufruf: planeten_backen.py ORDNER ZIELORDNER [PROBEBILD]
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

Image.MAX_IMAGE_PIXELS = None
q, z = sys.argv[1], sys.argv[2]
fertig = {}


def lade(n):
    return np.asarray(Image.open(f"{q}/{n}").convert("RGB")).astype(np.float32) / 255


def speichern(n, b, gr, guete=90):
    i = Image.fromarray((np.clip(b, 0, 1) * 255 + .5).astype(np.uint8)).resize(gr, Image.LANCZOS)
    i.save(f"{z}/{n}.jpg", quality=guete)
    fertig[n] = i


def kugel(b, h):
    v, u = np.meshgrid((np.arange(h) + .5) / h, (np.arange(2 * h) + .5) / (2 * h), indexing="ij")
    la, lo = (.5 - v) * np.pi, (u - .5) * 2 * np.pi
    return np.cos(la) * np.sin(lo), np.sin(la), np.cos(la) * np.cos(lo)


def scheibe(datei, mx, my, r, h=1024, dreh=0., mindest=.42, saett=1.):
    """Foto einer Scheibe -> Weltkarte ohne die Beleuchtung des Fotos."""
    b = lade(datei)
    x, y, t = kugel(b, h)
    w = np.radians(dreh)
    px, py = x * np.cos(w) - y * np.sin(w), x * np.sin(w) + y * np.cos(w)
    rand = np.minimum(1, .972 / np.maximum(np.hypot(px, py), 1e-6))
    k = np.stack([nd.map_coordinates(b[..., c], [my - py * r * rand, mx + px * r * rand], order=1, mode="nearest") for c in range(3)], 2)
    # Verlauf von Hell nach Dunkel schaetzen und herausrechnen, aber nur so weit das Foto noch Zeichnung hat.
    vorn = t > .15
    n = np.stack([np.ones(vorn.sum()), px[vorn], py[vorn], t[vorn]], 1)
    lum = k.mean(2)[vorn]
    a = np.linalg.lstsq(n, lum, rcond=None)[0]
    hell = a[0] + a[1] * px + a[2] * py + a[3] * np.abs(t)
    hell = hell / np.percentile(hell[vorn], 95)
    k = k / np.clip(hell, mindest, 1.2)[..., None]
    # Wo das Foto schwarz ist, stehen die Farben der hellen Seite. Im Spiel liegt dort ohnehin die Nacht.
    gut = (hell > mindest * .8) & (np.hypot(px, py) < .97)
    mittel = (k * gut[..., None]).sum((0, 1)) / gut.sum()
    zeile = (k * gut[..., None]).sum(1) + mittel * h * .15
    zeile = nd.gaussian_filter1d(zeile / (gut.sum(1) + h * .15)[:, None], h / 40, axis=0)
    misch = nd.gaussian_filter(np.clip((hell - mindest * .55) / (mindest * .5), 0, 1), h / 90)[..., None]
    k = k * misch + zeile[:, None] * (1 - misch)
    g = k.mean(2, keepdims=True)
    return g + (k - g) * saett


# --- Monde, die spaeter dazugekommen sind: planeten_backen.py ORDNER ZIELORDNER PROBEBILD monde
def rundum(datei, mx, my, r, farbe, mitte, kraft=1.0, saett=0., h=512, innen=.9, dunkel=.34, glatt=.28):
    """Foto einer Scheibe -> ganze Kugel. Vorn (u = 0.5) liegt das Foto. Raender und Rueckseite sind aus gedrehten Stuecken
    desselben Fotos ergaenzt, also keine echte Karte. Die Beleuchtung des Fotos ist herausgerechnet."""
    b = lade(datei)
    yy, xx = np.mgrid[:b.shape[0], :b.shape[1]]
    d = np.hypot(xx - mx, yy - my) / r
    drin = (d < .97).astype(np.float32)
    lum = b.mean(2)
    tief = nd.gaussian_filter(lum * drin, r * glatt) / np.maximum(nd.gaussian_filter(drin, r * glatt), 1e-4)
    nah = nd.gaussian_filter(lum * drin, r * .05) / np.maximum(nd.gaussian_filter(drin, r * .05), 1e-4)
    gut = (d < innen) & (nah > dunkel * np.percentile(nah[d < .9], 90))
    gut = nd.gaussian_filter(nd.binary_erosion(gut, iterations=max(1, int(r * .02))).astype(np.float32), r * .03)
    zeichnung = lum / np.maximum(tief, .02) - 1
    # Nahe der Nachtgrenze sind die Schatten lang. Ueberall gleich kraeftig, sonst saehe man die Stuecke.
    def stark(a):
        return np.sqrt(nd.gaussian_filter(a * a * gut, r * .16) / np.maximum(nd.gaussian_filter(gut, r * .16), 1e-3))
    st = stark(zeichnung)
    zeichnung = zeichnung / np.maximum(st, .02) * np.median(st[gut > .9])
    bunt = (b / np.maximum(lum, .03)[..., None])
    x, y, t = kugel(b, h)
    punkte = np.stack([x, y, t], 2)
    summe, gewicht = np.zeros((h, 2 * h, 4)), np.zeros((h, 2 * h, 1))
    rng = np.random.default_rng(5)
    for i in range(27):
        if i == 0:
            m = np.eye(3)
        else:
            z = 1 - 2 * (i - .5) / 26
            w = i * 2.39996
            vorn = np.array([np.sqrt(1 - z * z) * np.cos(w), z, np.sqrt(1 - z * z) * np.sin(w)])
            hilf = rng.standard_normal(3)
            re = np.cross(hilf, vorn)
            re /= np.linalg.norm(re)
            m = np.stack([re, np.cross(vorn, re), vorn])
        o = punkte @ m.T
        ort = [my - o[..., 1] * r, mx + o[..., 0] * r]
        g = nd.map_coordinates(gut, ort, order=1) * np.clip(o[..., 2] * 2.2 - .5, 0, 1)
        g = ((g * (1.5 if i == 0 else 1)) ** 26)[..., None]
        k = [nd.map_coordinates(q, ort, order=1) for q in (zeichnung, *(bunt[..., c] for c in range(3)))]
        summe += np.stack(k, 2) * g
        gewicht += g
    k = summe / np.maximum(gewicht, 1e-30)
    hell = np.clip(mitte * (1 + k[..., :1] * kraft), .02, 1)
    return hell * ((1 - saett) + k[..., 1:] * saett) * np.array(farbe)


def monde():
    speichern("kallisto", rundum("d_kallisto.jpg", 368, 375, 319.7, [1.0, .96, .90], .42, .9, .35), (1024, 512))
    speichern("miranda", rundum("d_miranda.jpg", 280, 288.8, 264.7, [1.0, 1.0, .99], .56, .9), (512, 256))
    speichern("ariel", rundum("d_ariel.jpg", 752.9, 662, 508.5, [1.0, .985, .96], .64, .8), (512, 256))
    speichern("umbriel", rundum("d_umbriel.jpg", 161, 153.9, 114, [1.0, .99, .97], .36, .9), (512, 256))
    speichern("titania", rundum("d_titania.jpg", 358.8, 368.2, 200.9, [1.0, .95, .90], .54, 1.0), (512, 256))
    speichern("oberon", rundum("d_oberon.jpg", 246.5, 248.5, 144.9, [1.0, .93, .88], .50, 1.0), (512, 256))
    speichern("deimos", rundum("d_deimos.jpg", 365, 380, 225, [1.0, .88, .76], .60, 1.2, h=256), (512, 256))
    # Triton: Weltkarte von Voyager 2. Der hohe Norden lag im Dunkeln und ist ergaenzt.
    t = lade("d_triton.jpg")
    da = nd.binary_erosion(t.max(2) > .05, iterations=26)
    leer = nd.distance_transform_edt(~da, return_distances=True, return_indices=True)
    fuell = nd.gaussian_filter(t[leer[1][0], leer[1][1]], (12, 80, 0), mode=("nearest", "wrap", "nearest")) * .5 + np.array([.62, .58, .52]) * .5
    r = np.random.default_rng(8).standard_normal(t.shape[:2])
    r = sum(nd.gaussian_filter(r, s, mode="wrap") * s for s in (5, 12, 30))
    fuell = fuell * (1 + .05 * r / r.std())[..., None]
    m = np.clip(leer[0] / 24, 0, 1)[..., None]
    t = t * (1 - m) + fuell * m
    g = t.mean(2, keepdims=True)
    # Die Karte ist aus Ultraviolett, Gruen und Violett gemischt. Mit blossem Auge waere Triton fast farblos, im Sueden zartrosa.
    sued = np.clip((np.linspace(0, 1, t.shape[0]) - .45) / .25, 0, 1)[:, None, None]
    speichern("triton", np.clip(g * 1.02 + (t - g) * .18, 0, 1) * (np.array([1.0, .97, .92]) * (1 - sued) + np.array([1.0, .93, .88]) * sued), (1024, 512))


def probe():
    t = Image.new("RGB", (512 * 4, 256 * 3))
    for i, (n, b) in enumerate(fertig.items()):
        t.paste(b.resize((512, 256)), (i % 4 * 512, i // 4 * 256))
    t.save(sys.argv[3])


if len(sys.argv) > 4:
    monde()
    probe()
    print({n: b.size for n, b in fertig.items()})
    sys.exit()

# --- Weltkarten
j = lade("jupiter_gross.jpg")
g = nd.gaussian_filter(j, (2.5, 2.5, 0))
j = np.clip(j + (j - g) * .9, 0, 1) ** 1.25 * np.array([1.06, .98, .90])
speichern("jupiter", j, (2048, 1024), 91)

m = np.asarray(Image.open(f"{q}/merkur_gross.jpg").convert("RGB")).astype(np.float32) / 255
g = m @ np.array([.45, .40, .15])                    # Falschfarben fast ganz zu Grau, nur ein warmer Hauch bleibt
g = np.where(g < .02, np.median(g), g)
m = np.clip(.40 + (g - np.median(g)) * 1.15, 0, 1)[..., None] * np.array([1.05, .98, .90]) + (m - g[..., None]) * .05
speichern("merkur", m, (1024, 512))

p = lade("pluto_gross.jpg")                           # Der Sueden lag bei der Ankunft der Sonde im Dunkeln
da = nd.binary_erosion(p.max(2) > .06, iterations=16)
leer = nd.distance_transform_edt(~da, return_distances=True, return_indices=True)
fuell = nd.gaussian_filter(p[leer[1][0], leer[1][1]], (9, 60, 0), mode=("nearest", "wrap", "nearest")) * .5 + np.array([.62, .52, .47]) * .5
rausch = np.random.default_rng(3).standard_normal(p.shape[:2])
rausch = sum(nd.gaussian_filter(rausch, s, mode="wrap") * s for s in (2, 5, 12))
fuell = fuell * (.86 + .10 * rausch / rausch.std())[..., None]
misch = np.clip(leer[0] / 24, 0, 1)[..., None]
speichern("pluto", p * (1 - misch) + fuell * misch, (1024, 512))

# --- Scheibenfotos: Mitte und Radius in Bildpunkten
mars = scheibe("d_mars.jpg", 640, 640, 632, mindest=.45, saett=.88)
speichern("mars", np.clip(mars, 0, 1) * np.array([1.0, .97, .93]), (2048, 1024), 88)
v = scheibe("d_venus.jpg", 564, 548, 466, 512, mindest=.5)
g = nd.gaussian_filter(v, (14, 14, 0))
v = .74 * np.array([1.0, .88, .66]) + (v - v.mean((0, 1))) * .8 + (v - g) * 1.6
speichern("venus", v, (1024, 512))
n = scheibe("d_neptun.jpg", 508, 523, 447, 512, mindest=.5, saett=.80)
speichern("neptun", np.clip(n, 0, 1) ** .95, (1024, 512))
speichern("io", np.clip(scheibe("d_io.jpg", 640, 640, 633, 512, mindest=.6), 0, 1) * np.array([1.0, .90, .72]), (512, 256))
speichern("europa", scheibe("d_europa.jpg", 1150, 1198, 1060, 512, dreh=-35, mindest=.4), (512, 256))
speichern("ganymed", scheibe("d_ganymed.jpg", 330, 392, 386, 512, mindest=.7, saett=.7) * .85, (512, 256))

# --- Uranus sieht im sichtbaren Licht fast glatt aus: Farbe aus dem Voyager-Foto, dazu ein Hauch von Baendern
u = lade("uranus.jpg")[250:262, 245:265].mean((0, 1))
y = np.linspace(-1, 1, 256)[:, None, None]
b = u / u.max() * np.array([.80, .98, 1.0]) * .82 * (1 + .05 * np.cos(y * 7) + .025 * np.cos(y * 19) + .10 * np.clip(-y - .3, 0, 1))
speichern("uranus", np.repeat(b, 512, 1), (256, 128), 95)

if len(sys.argv) > 3:
    probe()
print({n: b.size for n, b in fertig.items()})
