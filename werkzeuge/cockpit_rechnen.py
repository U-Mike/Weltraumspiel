#!/usr/bin/env python3
"""Rechnet die Cockpits als wirklichkeitsnahe Bilder (Blender Cycles, Strahlenverfolgung) und legt sie auf ein grobes Relief.
Im Spiel sitzt der Kopf immer an derselben Stelle. Darum genuegt ein sehr genaues Bild von dort, dazu die Tiefe fuer das 3D-Bild.
Aufruf: python cockpit_rechnen.py ART BILDORDNER ROHORDNER [BREITE] [PROBEN]     braucht: pip install bpy numpy pillow
Ergebnis: ART_farbe.webp (Farbe im weichen Licht, Alpha = Umriss), ART_licht.webp (R Sonne links, G rechts, B oben, je Viertel; A Eigenlicht),
ART_fest.bin und ART_rand.bin (Relief: x y z u v), ART_schirme.bin"""
import math, os, sys
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image

ART, BILD, ROH = sys.argv[1:4]
W = int(sys.argv[4]) if len(sys.argv) > 4 else 1792
PROBEN = int(sys.argv[5]) if len(sys.argv) > 5 else 48
TX, TY = .90, .52                    # halbe Bildgroesse in Entfernung 1, etwas mehr als das Spiel zeigt
H = round(W * TY / TX / 8) * 8
STIL = {  # Zierfarbe, Pult, Rahmen, Leder, Naht, Lampe, Rahmendicke, Abnutzung
    'cockpit': ((.75, .17, .02), (.050, .055, .062), (.20, .21, .23), (.016, .016, .018), (.55, .16, .03), (.15, .75, 1.), 1., .5),
    'cockpit_albatros': ((.10, .16, .30), (.30, .29, .27), (.56, .55, .51), (.10, .10, .105), (.6, .58, .5), (.4, 1., .5), 1.25, .25),
    'cockpit_libelle': ((.02, .42, .38), (.055, .07, .08), (.52, .55, .57), (.022, .03, .034), (.03, .55, .5), (.3, 1., .85), .62, .1),
    'cockpit_bueffel': ((.68, .38, .02), (.085, .078, .065), (.24, .215, .17), (.028, .022, .017), (.62, .38, .06), (1., .6, .15), 1.45, 1.),
    'cockpit_falke': ((.45, .015, .012), (.022, .022, .026), (.055, .055, .065), (.010, .010, .011), (.5, .02, .015), (1., .2, .12), .85, .6),
}
ZIER, PULT, RAHMEN, LEDER, NAHT, LAMPE, DICK, ALT = STIL[ART]
rng = np.random.default_rng(3)
bpy.ops.wm.read_factory_settings(use_empty=True)
SZ = bpy.context.scene


def V(x, y, z):
    """Spiel (rechts, hoch, zurueck) -> Blender (rechts, vorn, hoch)"""
    return Vector((x, -z, y))


# ------------------------------------------------------------ Stoffe
def stoff(name, farbe, rau=.5, metall=0., koernung=0., k_gross=60., leder=False, alt=0., leucht=0., lack=0., streifen=False, carbon=False):
    m = bpy.data.materials.new(name); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links; p = n['Principled BSDF']
    p.inputs['Base Color'].default_value = (*farbe, 1); p.inputs['Roughness'].default_value = rau; p.inputs['Metallic'].default_value = metall
    if lack: p.inputs['Coat Weight'].default_value = lack; p.inputs['Coat Roughness'].default_value = .12
    ko = n.new('ShaderNodeTexCoord').outputs['Object']; hoehe = None
    if leucht:
        p.inputs['Emission Color'].default_value = (*farbe, 1); p.inputs['Emission Strength'].default_value = 0; m['leucht'] = leucht
        return m
    if leder:
        a = n.new('ShaderNodeTexVoronoi'); a.feature = 'DISTANCE_TO_EDGE'; a.inputs['Scale'].default_value = 34; l.new(ko, a.inputs['Vector'])
        b = n.new('ShaderNodeMapRange'); b.inputs['From Max'].default_value = .16; l.new(a.outputs['Distance'], b.inputs['Value']); hoehe = b.outputs['Result']; koernung = koernung or .35
    elif koernung:
        a = n.new('ShaderNodeTexNoise'); a.inputs['Scale'].default_value = k_gross; a.inputs['Detail'].default_value = 5; l.new(ko, a.inputs['Vector']); hoehe = a.outputs['Fac']
    if hoehe:
        b = n.new('ShaderNodeBump'); b.inputs['Strength'].default_value = koernung; b.inputs['Distance'].default_value = .012; l.new(hoehe, b.inputs['Height']); l.new(b.outputs['Normal'], p.inputs['Normal'])
    # Fingerabdruecke, Staub und Kratzer: die Rauheit ist nirgends gleich
    a = n.new('ShaderNodeTexNoise'); a.inputs['Scale'].default_value = 3.3; a.inputs['Detail'].default_value = 9; a.inputs['Roughness'].default_value = .68; l.new(ko, a.inputs['Vector'])
    b = n.new('ShaderNodeMapRange'); b.inputs['From Min'].default_value, b.inputs['From Max'].default_value = .3, .7
    b.inputs['To Min'].default_value, b.inputs['To Max'].default_value = max(rau - .14, .04), min(rau + .16, 1); l.new(a.outputs['Fac'], b.inputs['Value']); l.new(b.outputs['Result'], p.inputs['Roughness'])
    mix = n.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'; mix.inputs['Factor'].default_value = 1.
    g = n.new('ShaderNodeMapRange'); g.inputs['From Min'].default_value, g.inputs['From Max'].default_value = .25, .75; g.inputs['To Min'].default_value, g.inputs['To Max'].default_value = .74, 1.18
    l.new(a.outputs['Fac'], g.inputs['Value']); mix.inputs[6].default_value = (*farbe, 1); l.new(g.outputs['Result'], mix.inputs[7]); aus = mix.outputs[2]
    if streifen or carbon:
        w = n.new('ShaderNodeTexWave' if streifen else 'ShaderNodeTexChecker'); w.inputs['Scale'].default_value = 1.1 if streifen else 46; l.new(ko, w.inputs['Vector'])
        if streifen: w.bands_direction = 'DIAGONAL'
        q = n.new('ShaderNodeMapRange'); q.inputs['From Min'].default_value, q.inputs['From Max'].default_value = (.48, .52) if streifen else (0, 1); q.inputs['To Min'].default_value = .03 if streifen else .55; l.new(w.outputs['Fac'], q.inputs['Value'])
        x = n.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs['Factor'].default_value = 1.; l.new(aus, x.inputs[6]); l.new(q.outputs['Result'], x.inputs[7]); aus = x.outputs[2]
    if alt:                                                  # An den Kanten ist der Lack bis aufs Metall abgegriffen.
        be = n.new('ShaderNodeBevel'); be.samples = 6; be.inputs['Radius'].default_value = .022
        ge = n.new('ShaderNodeNewGeometry'); d = n.new('ShaderNodeVectorMath'); d.operation = 'DOT_PRODUCT'; l.new(be.outputs['Normal'], d.inputs[0]); l.new(ge.outputs['Normal'], d.inputs[1])
        k = n.new('ShaderNodeMath'); k.operation = 'SUBTRACT'; k.inputs[0].default_value = 1.; l.new(d.outputs['Value'], k.inputs[1])
        fl = n.new('ShaderNodeTexNoise'); fl.inputs['Scale'].default_value = 9; fl.inputs['Detail'].default_value = 8; l.new(ko, fl.inputs['Vector'])
        fm = n.new('ShaderNodeMapRange'); fm.inputs['From Min'].default_value, fm.inputs['From Max'].default_value = .62 - .2 * alt, .74 - .1 * alt; l.new(fl.outputs['Fac'], fm.inputs['Value'])
        mu = n.new('ShaderNodeMath'); mu.operation = 'MULTIPLY'; l.new(k.outputs[0], mu.inputs[0]); l.new(fm.outputs['Result'], mu.inputs[1])
        mm = n.new('ShaderNodeMath'); mm.operation = 'MULTIPLY'; mm.use_clamp = True; mm.inputs[1].default_value = 9.; l.new(mu.outputs[0], mm.inputs[0])
        x = n.new('ShaderNodeMix'); x.data_type = 'RGBA'; l.new(mm.outputs[0], x.inputs['Factor']); l.new(aus, x.inputs[6]); x.inputs[7].default_value = (.42, .41, .39, 1); aus = x.outputs[2]
        if not metall: l.new(mm.outputs[0], p.inputs['Metallic'])
    l.new(aus, p.inputs['Base Color'])
    return m


M = dict(
    leder=stoff('leder', LEDER, .46, leder=True), pult=stoff('pult', PULT, .5, koernung=.25, k_gross=150, alt=ALT * .7, carbon=ART.endswith('falke')),
    rahmen=stoff('rahmen', RAHMEN, .42, koernung=.12, k_gross=90, alt=ALT, lack=.3 if ART.endswith('libelle') else 0.), polster=stoff('polster', tuple(c * .5 for c in RAHMEN) if not ART.endswith('albatros') else (.40, .39, .36), .8, koernung=.5, k_gross=220),
    gummi=stoff('gummi', (.010, .010, .011), .62, koernung=.2), stahl=stoff('stahl', (.50, .49, .47), .3, 1., koernung=.05), dunkel=stoff('dunkel', (.018, .019, .021), .38, koernung=.12, k_gross=200),
    zier=stoff('zier', ZIER, .36, alt=ALT, lack=.35, streifen=ART.endswith('bueffel')), zierglatt=stoff('zierglatt', ZIER, .4), taste=stoff('taste', (.075, .078, .085), .45), schrift=stoff('schrift', (.72, .72, .69), .6), rot=stoff('rot', (.50, .02, .012), .35),
    lampe=stoff('lampe', LAMPE, leucht=7.), warn=stoff('warn', (1., .42, .04), leucht=5.), gruen=stoff('gruen', (.12, .9, .25), leucht=4.), aus=stoff('aus', (.10, .04, .02), .25), nadel=stoff('nadel', (.9, .3, .05), .5),
)
glas = bpy.data.materials.new('glas'); glas.use_nodes = True                # Bildschirm: schwarzes Glas, wirft aber blaues Licht ins Cockpit
_p = glas.node_tree.nodes['Principled BSDF']; _p.inputs['Base Color'].default_value = (.004, .005, .006, 1); _p.inputs['Roughness'].default_value = .09
_e = glas.node_tree.nodes.new('ShaderNodeEmission'); _e.name = 'Schein'; _e.inputs['Color'].default_value = (.10, .5, .8, 1); _e.inputs['Strength'].default_value = 0
_w = glas.node_tree.nodes.new('ShaderNodeLightPath'); _a = glas.node_tree.nodes.new('ShaderNodeAddShader'); _x = glas.node_tree.nodes.new('ShaderNodeMixShader'); _l = glas.node_tree.links
_l.new(_p.outputs[0], _a.inputs[0]); _l.new(_e.outputs[0], _a.inputs[1]); _l.new(_w.outputs['Is Camera Ray'], _x.inputs[0]); _l.new(_a.outputs[0], _x.inputs[1]); _l.new(_p.outputs[0], _x.inputs[2]); _l.new(_x.outputs[0], glas.node_tree.nodes['Material Output'].inputs[0])
M['glas'] = glas


# ------------------------------------------------------------ Formen
def ding(name, ecken, flaechen, mat, fase=0., rund=2, weich=True, mw=None):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in ecken], [], flaechen); me.update()
    o = bpy.data.objects.new(name, me); SZ.collection.objects.link(o); me.materials.append(M[mat])
    if mw is not None: o.matrix_world = mw
    if weich: me.shade_smooth()
    if fase:
        b = o.modifiers.new('f', 'BEVEL'); b.width = fase; b.segments = rund; b.limit_method = 'ANGLE'; b.angle_limit = .6; b.harden_normals = True
    return o


def tafel(x, y, z, neigung=0., gier=0., roll=0.):
    """Lage einer Flaeche: ihr x nach rechts, y nach oben, z zum Piloten hin (Spielachsen)"""
    um = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    r = Matrix.Rotation(math.radians(gier), 4, 'Y') @ Matrix.Rotation(math.radians(neigung), 4, 'X') @ Matrix.Rotation(math.radians(roll), 4, 'Z')
    return um @ Matrix.Translation((x, y, z)) @ r


def kasten(t, ort, gr, mat, fase=.01, rund=2, drehung=0.):
    x, y, z = (g / 2 for g in gr)
    e = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return ding('k', e, f, mat, min(fase, min(gr) * .45), rund, mw=t @ Matrix.Translation(ort) @ Matrix.Rotation(math.radians(drehung), 4, 'X'))


def walze(t, ort, r1, r2, h, mat, n=24, fase=.004, kipp=(0, 0)):
    """steht auf der Flaeche und zeigt zum Piloten"""
    w = np.arange(n) * 2 * np.pi / n
    e = [(r1 * math.cos(a), r1 * math.sin(a), 0) for a in w] + [(r2 * math.cos(a), r2 * math.sin(a), h) for a in w]
    f = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return ding('w', e, f, mat, fase, mw=t @ Matrix.Translation(ort) @ Matrix.Rotation(math.radians(kipp[0]), 4, 'X') @ Matrix.Rotation(math.radians(kipp[1]), 4, 'Y'))


def kugel(t, ort, r, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1); o = bpy.context.object
    o.matrix_world = t @ Matrix.Translation(ort) @ Matrix.Diagonal((*(r if isinstance(r, tuple) else (r, r, r)), 1)); o.data.materials.append(M[mat]); o.data.shade_smooth(); return o


def schraube(t, ort, r=.022):
    walze(t, ort, r * 1.25, r * 1.25, .003, 'dunkel', 16, 0); walze(t, ort, r, r * .86, .010, 'stahl', 18, .002)
    kasten(t @ Matrix.Translation(ort) @ Matrix.Rotation(rng.uniform(0, 3), 4, 'Z'), (0, 0, .0095), (r * 1.4, r * .28, .003), 'dunkel', 0)


def worte(t, ort, s, gr=.034, mat='schrift', mitte=True):
    c = bpy.data.curves.new('t', 'FONT'); c.body = s; c.size = gr; c.align_x = 'CENTER' if mitte else 'LEFT'; c.align_y = 'CENTER'; c.extrude = .0008
    o = bpy.data.objects.new('t', c); SZ.collection.objects.link(o); c.materials.append(M[mat]); o.matrix_world = t @ Matrix.Translation(ort)


def linie(p, n=60):
    """glatte Kurve durch die Punkte"""
    p = np.array(p, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); aus = []
    m = len(p) - 1
    for s in np.linspace(0, m - 1e-6, n):
        i = int(s); u = s - i; a, b, c, d = q[i:i + 4]
        aus.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(aus)


def holm(pts, profil, mat, versatz=(0, 0), fase=.015, n=60, zum_auge=True):
    """Profil (quer, tief) entlang einer Kurve; tief zeigt zum Piloten"""
    k = linie(pts, n); e = []; m = len(profil)
    for i, p in enumerate(k):
        r = k[min(i + 1, n - 1)] - k[max(i - 1, 0)]; r /= np.linalg.norm(r)
        a = -p / np.linalg.norm(p); s = np.cross(r, a); s /= np.linalg.norm(s); t = np.cross(s, r)
        if np.dot(t, a) < 0: t = -t
        e += [V(*(p + s * (x + versatz[0]) + t * (y + versatz[1]))) for x, y in profil]
    f = [(i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j) for i in range(n - 1) for j in range(m)] + [tuple(range(m)), tuple(range((n - 1) * m, n * m))[::-1]]
    o = ding('h', e, f, mat, fase, 3); me = o.data
    bm = __import__('bmesh').new(); bm.from_mesh(me); __import__('bmesh').ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    return k


def rohr(pts, r, mat, n=50, m=10):
    holm(pts, [(r * math.cos(a), r * math.sin(a)) for a in np.arange(m) * 2 * np.pi / m], mat, fase=0, n=n)


def beide(p, s): return [(x * s, y, z) for x, y, z in p]


def bolzen(k, abstand, versatz, r):
    """Schrauben entlang eines Holms, zum Piloten hin"""
    weg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(k, axis=0), axis=1))]
    for w in np.arange(abstand * .5, weg[-1], abstand):
        i = min(np.searchsorted(weg, w), len(k) - 1); p = k[i]; a = -p / np.linalg.norm(p)
        q = V(*(p + a * versatz)); z = V(*a).normalized(); o = z.to_track_quat('Z', 'Y').to_matrix().to_4x4(); o.translation = q; schraube(o, (0, 0, 0), r)


# ------------------------------------------------------------ Kanzel
def sprosse(p, b, d, schwer=True):
    b *= DICK; d *= DICK
    for s in (-1, 1):
        q = beide(p, s)
        k = holm(q, [(-b, -d), (b, -d), (b, d * .55), (b * .62, d), (-b * .62, d), (-b, d * .55)], 'rahmen')
        holm(q, [(-b * 1.28, -d * 1.0), (b * 1.28, -d * 1.0), (b * 1.28, -d * .45), (-b * 1.28, -d * .45)], 'gummi', fase=.01)
        if schwer:
            holm(q, [(-b * .34, d * .9), (b * .34, d * .9), (b * .30, d * 1.10), (-b * .30, d * 1.10)], 'polster', fase=.012)
            bolzen(k, .55, d * 1.10, .020 * min(DICK, 1.2))


if ART == 'cockpit':
    sprosse([(3.05, -1.7, -3.9), (3.0, -.7, -4.1), (2.82, .3, -4.2), (2.45, 1.25, -4.15), (1.75, 1.88, -4.0), (.9, 2.10, -3.95), (0, 2.16, -3.95)], .105, .13)
    sprosse([(1.95, 1.75, -4.02), (2.7, 2.2, -2.9), (3.2, 2.3, -1.6)], .08, .11); sprosse([(4.4, -1.5, -2.6), (4.35, -.2, -2.7), (3.9, 1.2, -2.5), (3.2, 2.3, -1.6)], .10, .14)
elif ART == 'cockpit_albatros':
    sprosse([(2.95, -1.6, -4.0), (3.05, -.6, -4.05), (3.05, .75, -4.0), (2.75, 1.45, -3.95), (2.1, 1.80, -3.95), (1, 1.88, -3.95), (0, 1.89, -3.95)], .155, .13)
    sprosse([(3.05, .1, -4.0), (4.6, .15, -2.9)], .11, .11); sprosse([(2.45, 1.7, -3.95), (3.4, 2.5, -2.6)], .11, .11)
    for s in (-1, 1): rohr(beide([(3.0, -.62, -3.68), (3.0, -.55, -3.50), (3.03, 0, -3.46), (3.0, .5, -3.50), (3.0, .57, -3.68)], s), .034, 'zierglatt')
elif ART == 'cockpit_libelle':
    sprosse([(4.3, -1.6, -2.7), (4.35, -.4, -2.9), (3.9, .9, -3.0), (2.9, 1.95, -3.0), (1.5, 2.6, -2.95), (0, 2.8, -2.9)], .08, .10)
    sprosse([(2.35, -1.35, -4.1), (2.62, -.3, -4.4), (2.45, .9, -4.35), (1.75, 1.75, -4.05), (.9, 2.05, -3.9), (0, 2.12, -3.9)], .075, .09, False)
elif ART == 'cockpit_bueffel':
    sprosse([(2.75, -1.45, -4.3), (2.78, 0, -4.2), (2.75, 1.7, -4.05)], .15, .15); sprosse([(4.4, -1.4, -2.9), (4.3, 0, -2.8), (4.2, 1.8, -2.7)], .15, .18)
    t = tafel(0, 1.93, -3.95, 14); kasten(t, (0, .2, 0), (7.4, .62, .4), 'pult', .06, 4); kasten(t, (0, -.115, .06), (7.4, .07, .34), 'zier', .02)
    for i in range(-6, 7):
        if i % 3 == 0: kasten(t, (i * .38, .02, .205), (.24, .10, .02), 'dunkel', .01); kasten(t, (i * .38, .02, .217), (.17, .05, .012), 'warn' if i else 'lampe', .005)
        else: walze(t, (i * .38, .02, .20), .035, .03, .02, 'stahl'); walze(t, (i * .38, .02, .215), .012, .016, .085, 'stahl', kipp=(28 * rng.choice((-1, 1)), 0))
else:
    sprosse([(3.7, -1.75, -3.1), (3.15, -.5, -4.0), (2.3, .8, -4.4), (1.2, 1.65, -4.3), (0, 1.98, -4.05)], .085, .14); sprosse([(2.3, .8, -4.4), (3.4, 1.4, -3.2), (3.9, 1.9, -1.8)], .07, .12)
    holm([(0, 1.98, -4.05), (0, 2.75, -2.6)], [(-.07, -.1), (.07, -.1), (.07, .1), (-.07, .1)], 'rahmen')
if ART != 'cockpit_bueffel':                                        # Kabelbuendel laeuft am Holm entlang nach unten
    for s in (-1, 1):
        for i in range(3): rohr(beide([(3.35 + i * .06, -1.7, -3.55), (3.36 + i * .06, -1.0, -3.72), (3.33 + i * .05, -.4, -3.86 + .02 * i), (3.6 + i * .06, .2, -3.5)], s), .022, ['gummi', 'zierglatt', 'gummi'][i])

# ------------------------------------------------------------ Blendschutz: Leder mit Naht
falke, bueffel = ART == 'cockpit_falke', ART == 'cockpit_bueffel'
KANTE = [(-4.2, -1.42, -2.75), (-3.0, -1.16, -3.45), (-1.7, -1.00, -3.80), (-.8, -.955, -3.90), (0, -.94, -3.93)]
if falke: KANTE = [(-4.2, -1.62, -2.7), (-3.0, -1.32, -3.4), (-1.7, -1.05, -3.85), (-.8, -.93, -4.02), (0, -.89, -4.06)]
if bueffel: KANTE = [(-4.2, -1.06, -2.9), (-3.0, -1.0, -3.55), (-1.7, -.97, -3.82), (-.8, -.96, -3.88), (0, -.96, -3.89)]
KANTE = KANTE + [(-x, y, z) for x, y, z in KANTE[:-1]][::-1]
k = linie(KANTE, 121)
quer = [(-.16, -2.6), (-.06, -1.9), (.015, -1.1), (.035, -.5), (.030, -.16), (.012, -.04), (-.035, .010), (-.085, .0), (-.115, -.05), (-.12, -.16), (-.12, -.55), (-.3, -.62), (-1.6, -.62)]
e = [V(p[0] * (1 - .05 * z), p[1] + y, p[2] + z) for p in k for y, z in quer]; m = len(quer)
haube = ding('haube', e, [(i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1) for i in range(120) for j in range(m - 1)], 'leder')
u = haube.modifiers.new('u', 'SUBSURF'); u.render_levels = u.levels = 2
for z0, y0 in ((-.105, .033), (-.150, .036)):                       # doppelte Naht
    w = linie(KANTE, 900); weg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(w, axis=0), axis=1))]
    for a in np.arange(0, weg[-1], .062):
        i, j = np.searchsorted(weg, a), min(np.searchsorted(weg, a + .042), 899)
        if i < 899: p, q = w[i] + (0, y0, z0), w[j] + (0, y0, z0); v = V(*q) - V(*p); o = v.to_track_quat('X', 'Z').to_matrix().to_4x4(); o.translation = (V(*p) + V(*q)) / 2; kugel(o, (0, 0, 0), (.026, .0085, .0085), 'schrift' if ART.endswith('albatros') else 'zierglatt')
if ART != 'cockpit_libelle':                                         # Lueftungsschlitze auf der Haube
    for s in (-1, 1):
        for i in range(9): kasten(tafel(s * 1.5, -.945, -4.55, -90, s * 6), (-.52 + i * .13, 0, 0), (.075, .34, .05), 'dunkel', .008)

# ------------------------------------------------------------ Pult mit drei Bildschirmen
SCHIRME = [(-1.66, -1.475, -3.72, 1.32, .50, 17), (0, -1.45, -3.90, 1.50, .55, 0), (1.66, -1.475, -3.72, 1.32, .50, -17)]
NEIG = -24
def schirm(x, y, z, w, h, g, nr):
    t = tafel(x, y, z, NEIG, g)
    kasten(t, (0, .0, -.055), (w + .30, h + .32, .08), 'pult', .035, 4)
    for a, b, c, d in ((0, h / 2 + .035, w + .15, .07), (0, -h / 2 - .035, w + .15, .07), (-w / 2 - .035, 0, .07, h), (w / 2 + .035, 0, .07, h)): kasten(t, (a, b, .012), (c, d, .055), 'dunkel', .016, 3)
    kasten(t, (0, 0, -.004), (w, h, .012), 'glas', .001)
    for a in (-1, 1):
        for b in (-1, 1): schraube(t, (a * (w / 2 + .115), b * (h / 2 + .115), -.014), .021)
    n = 7
    for i in range(n):
        a = (i - (n - 1) / 2) * w / n
        kasten(t, (a, -h / 2 - .042, .040), (.105, .040, .022), 'taste', .008, 3); kasten(t, (a, h / 2 + .042, .040), (.105, .040, .022), 'taste', .008, 3)
        worte(t, (a, -h / 2 - .042, .0522), [['SCHILD', 'SYS', 'LUFT', 'STROM', 'TEMP', 'TANK', 'PRÜF'], ['KURS', 'ZIEL', 'KARTE', 'WARP', 'LAGE', 'FUNK', 'WAHL'], ['SCHUB', 'IMPULS', 'DÜSE', 'KÜHL', 'PUMPE', 'DRUCK', 'HILFE']][nr][i], .021)
        worte(t, (a, h / 2 + .042, .0522), str(i + 1), .024)
    return t


T = [schirm(*s, i) for i, s in enumerate(SCHIRME)]
def schalter(t, x, y, an=True, schutz=False, wort=''):
    walze(t, (x, y, -.012), .034, .030, .012, 'stahl', 6); walze(t, (x, y, 0), .017, .017, .018, 'dunkel'); walze(t, (x, y, .012), .0085, .013, .085, 'stahl', kipp=(-24 if an else 24, 0))
    if schutz:
        for a in (-1, 1): kasten(t, (x + a * .042, y, .03), (.008, .12, .085), 'rot', .004)
        kasten(t, (x, y + .058, .045), (.092, .010, .055), 'rot', .004)
    if wort: worte(t, (x, y - .075, -.013), wort, .020)
def knopf(t, x, y, r=.05, wort=''):
    walze(t, (x, y, -.014), r * 1.25, r * 1.2, .012, 'dunkel', 32); walze(t, (x, y, -.004), r, r * .88, .06, 'taste', 28, .006)
    kasten(t @ Matrix.Translation((x, y, .058)) @ Matrix.Rotation(rng.uniform(-2, 2), 4, 'Z'), (0, r * .45, 0), (.008, r * .7, .004), 'schrift', 0)
    for i in range(9): a = math.radians(-130 + i * 32.5); kasten(t @ Matrix.Translation((x + math.sin(a) * r * 1.55, y + math.cos(a) * r * 1.55, -.013)) @ Matrix.Rotation(-a, 4, 'Z'), (0, 0, 0), (.004, .016, .002), 'schrift', 0)
    if wort: worte(t, (x, y - r * 2.1, -.013), wort, .021)
def lampe(t, x, y, mat, wort=''):
    kasten(t, (x, y, -.006), (.13, .055, .018), 'dunkel', .006); kasten(t, (x, y, .006), (.112, .038, .010), mat, .004)
    if wort: worte(t, (x, y, .0118), wort, .020, 'dunkel')
def uhr(t, x, y, r, wert, wort):
    walze(t, (x, y, -.014), r * 1.18, r * 1.10, .035, 'stahl' if ART != 'cockpit_libelle' else 'dunkel', 48, .006); walze(t, (x, y, .0212), r * .98, r * .98, .001, 'dunkel', 48, 0)
    for i in range(21):
        a = math.radians(-135 + i * 13.5); lang = .20 if i % 5 == 0 else .11
        kasten(t @ Matrix.Translation((x, y, .0235)) @ Matrix.Rotation(-a, 4, 'Z'), (0, r * (.9 - lang / 2), 0), (r * (.045 if i % 5 == 0 else .025), r * lang, .001), 'schrift' if i < 17 else 'rot', 0)
    kasten(t @ Matrix.Translation((x, y, .030)) @ Matrix.Rotation(-math.radians(-135 + 270 * wert), 4, 'Z'), (0, r * .32, 0), (r * .06, r * .86, .003), 'nadel', 0); walze(t, (x, y, .024), r * .14, r * .11, .014, 'dunkel')
    worte(t, (x, y - r * .48, .0225), wort, r * .24)


for s in (-1, 1):                                                    # zwischen den Schirmen: Schalterleisten
    t = tafel(s * .985, -1.455, -3.87, NEIG, -s * 8); kasten(t, (0, 0, -.045), (.17, .86, .05), 'pult', .012)
    for i, y in enumerate((.20, .02, -.16)): schalter(t, 0, y, i != 1, i == 1, [['PUMPE', 'NOT', 'LICHT'], ['HEIZ', 'NOT', 'FUNK']][s > 0][i])
    t = tafel(s * 2.66, -1.46, -3.30, NEIG, -s * 30)                 # aussen: Uhren, Knoepfe, Lampen
    kasten(t, (0, 0, -.055), (.72, .84, .08), 'pult', .03, 4)
    for a in (-1, 1):
        for b in (-1, 1): schraube(t, (a * .325, b * .375, -.014), .020)
    uhr(t, -.155, .17, .125, .62 if s < 0 else .45, 'bar' if s < 0 else 'kN'); uhr(t, .165, .17, .125, .30 if s < 0 else .71, '°C' if s < 0 else 'kW')
    for i in range(3): knopf(t, -.21 + i * .21, -.11, .042, [['LUFT', 'WASSER', 'LICHT'], ['BLENDE', 'TON', 'RADAR']][s > 0][i])
    for i in range(4): lampe(t, -.225 + i * .15, -.285, ['gruen', 'gruen', 'aus', 'warn'][i] if s < 0 else ['lampe', 'aus', 'gruen', 'gruen'][i])
t = tafel(0, -1.065, -3.86, -8)                                      # Warnlampen unter der Haube
kasten(t, (0, 0, -.03), (2.1, .10, .05), 'dunkel', .012)
for i in range(11): lampe(t, (i - 5) * .18, 0, {1: 'gruen', 2: 'gruen', 5: 'lampe', 8: 'warn'}.get(i, 'aus'))
o = tafel(0, -1.9, -3.75, NEIG); kasten(o, (0, -.12, -.12), (7, .9, .06), 'pult', .02)     # Blech unter allem

for s in (-1, 1):                                                    # Seitenkonsolen mit Schubhebel und Steuerknueppel
    t = tafel(s * 3.35, -1.62, -2.95, -78, -s * 10)
    kasten(t, (0, 0, -.12), (1.25, 1.7, .24), 'pult', .05, 4); kasten(t, (-s * .615, 0, -.09), (.05, 1.7, .10), 'zier', .012)
    for i in range(3): schalter(t, s * (.02 + .14 * i), .52, i % 2 == 0)
    if s < 0:
        kasten(t, (.18, .30, .012), (.30, .62, .03), 'dunkel', .02, 3); kasten(t, (.18, .30, .03), (.045, .54, .012), 'gummi', 0)
        walze(t, (.18, .32, .0), .030, .026, .34, 'stahl', kipp=(-16, 0)); g = t @ Matrix.Translation((.18, .415, .34)); kugel(g, (0, 0, 0), (.115, .075, .085), 'leder'); kasten(g, (0, .055, .035), (.10, .03, .03), 'zierglatt', .01)
    else:
        walze(t, (-.18, .30, 0), .13, .09, .07, 'gummi', 32); walze(t, (-.18, .30, .06), .085, .045, .07, 'gummi', 32); walze(t, (-.18, .30, .10), .036, .042, .16, 'dunkel'); g = t @ Matrix.Translation((-.18, .31, .30))
        kugel(g, (0, 0, .06), (.062, .068, .17), 'leder'); walze(g, (-.01, .02, .19), .026, .022, .03, 'rot'); kasten(g, (0, .066, .09), (.035, .03, .07), 'zierglatt', .01)

# ------------------------------------------------------------ Licht, Kamera, Rechnen
ka = bpy.data.cameras.new('k'); ka.sensor_width = 2 * TX; ka.lens = 1.; ka.sensor_fit = 'HORIZONTAL'; ka.clip_start = .05
ko = bpy.data.objects.new('k', ka); SZ.collection.objects.link(ko); ko.rotation_euler = (math.pi / 2, 0, 0); SZ.camera = ko
SZ.render.engine = 'CYCLES'; c = SZ.cycles; c.samples = PROBEN; c.use_adaptive_sampling = True; c.adaptive_threshold = .02; c.use_denoising = True; c.denoiser = 'OPENIMAGEDENOISE'; c.max_bounces = 5; c.glossy_bounces = 3; c.caustics_reflective = False; c.sample_clamp_indirect = 4.
SZ.render.film_transparent = True; SZ.render.resolution_x, SZ.render.resolution_y = W, H; SZ.render.image_settings.file_format = 'OPEN_EXR'; SZ.render.image_settings.color_mode = 'RGBA'; SZ.render.image_settings.color_depth = '16'; SZ.render.use_persistent_data = True
welt = bpy.data.worlds.new('w'); SZ.world = welt; welt.use_nodes = True; wn, wl = welt.node_tree.nodes, welt.node_tree.links; hg = wn['Background']
g = wn.new('ShaderNodeTexCoord'); se = wn.new('ShaderNodeSeparateXYZ'); wl.new(g.outputs['Generated'], se.inputs[0]); mr = wn.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = -.6; mr.inputs['From Max'].default_value = .9; mr.inputs['To Min'].default_value = .10; mr.inputs['To Max'].default_value = 1.
ad = wn.new('ShaderNodeMath'); ad.inputs[1].default_value = .55; wl.new(se.outputs['Z'], ad.inputs[0]); ad.operation = 'MULTIPLY_ADD'; wl.new(se.outputs['Y'], ad.inputs[2]); wl.new(ad.outputs[0], mr.inputs['Value']); wl.new(mr.outputs[0], hg.inputs['Color'])
def lampe_an(typ, ort, richtung, kraft, groesse=0.):
    l = bpy.data.lights.new('l', typ); l.energy = kraft; o = bpy.data.objects.new('l', l); SZ.collection.objects.link(o); o.location = V(*ort); o.rotation_euler = V(*richtung).to_track_quat('-Z', 'Y').to_euler()
    if typ == 'SUN': l.angle = .06
    else: l.size = groesse
    return o
decke = lampe_an('AREA', (0, 2.2, .4), (0, -.9, -1), 60, 2.2); decke.visible_glossy = False
def sonne(d): return lampe_an('SUN', (0, 0, 0), [-x for x in d], 3.2)
SONNEN = [sonne((-.74, .50, -.45)), sonne((.74, .50, -.45)), sonne((0, .80, -.45))]
def bild(name, umgebung, an, eigen):
    hg.inputs['Strength'].default_value = umgebung; decke.hide_render = umgebung == 0
    for i, s in enumerate(SONNEN): s.hide_render = i != an
    for q in bpy.data.materials:
        if 'leucht' in q: q.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = q['leucht'] if eigen else 0
    _e.inputs['Strength'].default_value = .7 if eigen else 0
    SZ.render.filepath = f'{ROH}/{ART}_{name}.exr'; bpy.ops.render.render(write_still=True)
    b = bpy.data.images.load(SZ.render.filepath); a = np.empty(W * H * 4, 'f4'); b.pixels.foreach_get(a); os.remove(SZ.render.filepath); return a.reshape(H, W, 4)[::-1]


grund = bild('g', .8, -1, False); alpha = np.clip(grund[..., 3], 0, 1); eins = np.maximum(alpha, .02)[..., None]
lum = lambda b: (b[..., :3] / eins) @ (.3, .55, .15)
sterne = [lum(bild(f's{i}', 0, i, False)) for i in range(3)]; eigen = bild('e', 0, -1, True)
farbe = grund[..., :3] / eins; hell = lum(grund); teiler = hell + .004
# Lampen: Farbe kommt aus dem Eigenlicht selbst, wo es viel staerker ist als das weiche Licht
el = np.minimum(lum(eigen), 1.6); an = np.clip(el - .55, 0, 1)[..., None]; ef = eigen[..., :3] / eins; farbe = farbe * (1 - an) + an * ef / np.maximum(ef.max(2, keepdims=True), 1e-4) * .6
teiler = farbe @ (.3, .55, .15) + .004
srgb = lambda x: np.where(x <= .0031308, x * 12.92, 1.055 * np.clip(x, 1e-9, None) ** (1 / 2.4) - .055)
def fuellen(b):
    """Farbe ueber den Umriss hinausziehen, sonst entstehen helle oder dunkle Saeume"""
    from scipy.ndimage import distance_transform_edt
    i = distance_transform_edt(alpha < .6, return_distances=False, return_indices=True); return b[i[0], i[1]]
farbe = fuellen(np.clip(farbe * 1.5, 0, 1))
Image.fromarray((np.dstack([srgb(farbe), alpha]) * 255 + .5).astype('u1'), 'RGBA').save(f'{BILD}/{ART}_farbe.webp', quality=90, method=6, exact=True)
licht = [fuellen(np.sqrt(np.clip(s / teiler / 40, 0, 1))) for s in sterne] + [fuellen(np.sqrt(np.clip(el / teiler / 8, 0, 1)))]   # Wurzel: feiner im Dunkeln
Image.fromarray((np.dstack(licht) * 255 + .5).astype('u1'), 'RGBA').save(f'{BILD}/{ART}_licht.webp', quality=88, method=6, exact=True)

# ------------------------------------------------------------ Relief fuer das 3D-Bild
NX, NY = 128, 74; dg = bpy.context.evaluated_depsgraph_get(); tief = np.full((NY + 1, NX + 1), np.nan)
for j in range(NY + 1):
    for i in range(NX + 1):
        x, y = (i / NX * 2 - 1) * TX, (1 - j / NY * 2) * TY; r = V(x, y, -1); ok, wo, *_ = SZ.ray_cast(dg, Vector((0, 0, 0)), r.normalized())
        if ok: tief[j, i] = wo.y
from scipy.ndimage import distance_transform_edt
i = distance_transform_edt(np.isnan(tief), return_distances=False, return_indices=True); tief = np.clip(tief[i[0], i[1]], 2.2, 7)
fest, rand = [], []
P = lambda j, i: ((i / NX * 2 - 1) * TX * tief[j, i], (1 - j / NY * 2) * TY * tief[j, i], -tief[j, i], i / NX, j / NY)
for j in range(NY):
    for i in range(NX):
        a = alpha[max(int(j * H / NY) - 1, 0):int((j + 1) * H / NY) + 2, max(int(i * W / NX) - 1, 0):int((i + 1) * W / NX) + 2]
        if a.max() < .02: continue
        q = [P(j, i), P(j, i + 1), P(j + 1, i + 1), P(j + 1, i)]; (fest if a.min() > .985 else rand).extend([q[0], q[1], q[2], q[0], q[2], q[3]])
np.array(fest, '<f4').tofile(f'{ROH}/{ART}_fest.bin'); np.array(rand, '<f4').tofile(f'{ROH}/{ART}_rand.bin')
if ART == 'cockpit':
    aus = []
    for nr, (x, y, z, w, h, g) in enumerate(SCHIRME):
        t = tafel(x, y, z, NEIG, g); q = []
        for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1)): p = t @ Vector((a * w / 2, b * h / 2, .01)); q.append((p.x * .99, p.z * .99, -p.y * .99, (a + 1) / 2 + nr, (1 - b) / 2))
        aus += [q[0], q[1], q[2], q[0], q[2], q[3]]
    np.array(aus, '<f4').tofile(f'{ROH}/cockpit_schirme.bin')
print('FERTIG', ART, len(fest) // 3, len(rand) // 3, 'Median', float(np.median(farbe[alpha > .9])))
