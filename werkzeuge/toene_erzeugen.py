#!/usr/bin/env python3
"""Erzeugt alle Klaenge und die Musik rechnerisch (keine fremden Aufnahmen).
Aufruf: toene_erzeugen.py ZIELORDNER   (braucht numpy und ffmpeg)"""
import sys
import numpy as np
import klangbau
from klangbau import *
rng = klangbau.rng
def schreib(*a): klangbau.schreib(sys.argv[1], *a)
# --- Laser: kurzer, weicher Impuls statt schrillem Piepen, denn er ist oft zu hoeren
a = t(.22); schreib('laser', aus((gleit(900 * np.exp(-a * 16) + 170) * .8 + gleit(1800 * np.exp(-a * 20) + 340) * .25) * np.exp(-a * 18) + filt(rausch(.22), 5000, 900) * np.exp(-a * 60) * .5), .6)
def knall(s, tief, k):
    a = t(s); x = filt(rausch(s), tief) * np.exp(-a * k) * 5 + gleit(90 * np.exp(-a * 5) + 28) * np.exp(-a * k * .8) * 1.3
    kn = np.zeros_like(a)
    for _ in range(26):
        i = int(rng.uniform(0, .55) ** 1.6 * s * SR); l = int(.03 * SR); e = min(len(a), i + l); kn[i:e] += rng.standard_normal(e - i) * np.exp(-np.arange(e - i) / 300) * rng.uniform(.1, .5)
    return aus(np.tanh(x + filt(kn, 3500, 300) * np.exp(-a * k * .6)), .1)
schreib('explosion_gross', knall(1.9, 420, 2.6), .95); schreib('explosion_klein', knall(.8, 900, 6), .75)
a = t(.7); schreib('treffer', aus(np.tanh(filt(rausch(.7), 700) * np.exp(-a * 9) * 6 + gleit(140 * np.exp(-a * 9) + 40) * np.exp(-a * 6) * 2)), .95)
a = t(1.6); gl = lambda f, k: np.sin(2 * np.pi * f * a) * np.exp(-a * k)
schreib('ring', aus(gl(523.25, 3) + gl(784, 3.5) * .6 + gl(1046.5, 4) * .5 + gl(1571, 6) * .25 + gl(2637, 9) * .1, .2), .7)
a = t(.6); schreib('kristall', aus(gl(1318.5, 8) + np.roll(gl(1975.5, 8), int(.06 * SR)) * (a > .06) * .8 + gl(3951, 14) * .15), .5)
a = t(1.5); schreib('impuls', aus(gleit(60 + 500 * np.exp(-a * 7)) * np.exp(-a * 3) + filt(rausch(1.5), 1800) * np.exp(-((a - .12) / .16) ** 2) * 1.5 + gleit(45 + a * 0) * np.exp(-a * 2.2) * .9, .2), .9)
a = t(1.4); schreib('schub', aus(filt(rausch(1.4), 1500, 80) * np.minimum(a * 5, 1) * np.exp(-a * 2.2) * 3 + gleit(70 + 90 * np.minimum(a * 2, 1)) * np.exp(-a * 2.5) * .6, .3), .8)
a = t(.07); schreib('klick', aus(np.sin(2 * np.pi * 880 * a) * np.exp(-a * 70)), .35)
a = t(.5); schreib('warnung', aus((np.sin(2 * np.pi * 440 * a) + .4 * np.sin(2 * np.pi * 880 * a)) * (np.sin(2 * np.pi * 4 * a) > 0)), .35)
a = t(1.7); schreib('bergung', aus(sum(np.where(a > v, np.sin(2 * np.pi * f * (a - v)) * np.exp(-(a - v) * 3.2), 0) for v, f in ((0, 587.33), (.09, 739.99), (.18, 880), (.30, 1174.66))) + gl(293.66, 2) * .4, .3), .7)
a = t(.35); schreib('signal', aus(np.sin(2 * np.pi * 1480 * a) * np.minimum(a / .01, 1) * np.where(a > .16, np.exp(-(a - .16) * 40), 1) + np.where(a > .2, np.sin(2 * np.pi * 1480 * a) * .15 * np.exp(-(a - .2) * 14), 0)), .35)
zuf = rng.bit_generator.state                                   # Neue Klaenge duerfen den Zufall der folgenden nicht verschieben.
a = t(3.4); k = np.clip(a / 1.7, 0, 1); b = np.maximum(a - 1.7, 0)     # Warp: Anlauf steigt an, dann ein tiefer Schlag und Nachhall
x = gleit(48 + 330 * k ** 3) * k ** 1.4 * .55 + gleit(72 + 495 * k ** 3) * k ** 2 * .30 + filt(rausch(3.4), 2400, 200) * k ** 4 * 1.5
x = x * np.where(b > 0, np.exp(-b * 9), 1) + (a > 1.7) * (gleit(38 + 120 * np.exp(-b * 8)) * np.exp(-b * 2.4) * 1.5 + filt(rausch(3.4), 900) * np.exp(-b * 4) * 2.2)
schreib('warp', aus(np.tanh(x * .9), .3), .9)
a = t(1.8); schreib('ankunft', aus(np.tanh(gleit(52 + 420 * np.exp(-a * 4.5)) * np.exp(-a * 2.6) * 1.2 + filt(rausch(1.8), 1500, 90) * np.exp(-a * 3.5) * 2.2), .3), .85)
a = t(2.2); schreib('landung', aus(filt(rausch(2.2), 900, 70) * np.minimum(a * 4, 1) * np.exp(-np.maximum(a - 1.1, 0) * 4) * 2.2 + (a > 1.25) * gleit(62 + 0 * a) * np.exp(-np.maximum(a - 1.25, 0) * 11) * 1.4, .2), .8)
rng.bit_generator.state = zuf
n = 4 * SR; x = np.zeros(n)                                    # Triebwerk: nahtlose Schleife (ganze Schwingungen)
a = np.arange(n) / SR
for f, s in ((55, 1), (82.5, .5), (110, .35), (165, .15), (55.25, .8), (110.5, .3)): x += s * np.sin(2 * np.pi * f * a + rng.uniform(0, 6))
F = np.fft.rfftfreq(n, 1 / SR); S = np.fft.rfft(rng.standard_normal(n)) / np.sqrt(1 + (F / 260) ** 4); r = np.fft.irfft(S, n); r /= r.std()
schreib('triebwerk', x + r * 1.3, .7)

# Motoren der Renndrohne: vier fast gleich schnelle Rotoren mit drei Blaettern, sie schweben gegeneinander. Ohne Zufall aus rng, damit alles danach gleich bleibt.
x = np.zeros(n)
for f0, ph in ((146, 0.), (147.25, 1.3), (149.5, 2.9), (144.75, 4.4)):
    w = 2 * np.pi * f0 * a + .5 * np.sin(2 * np.pi * .5 * a + ph) + ph
    for k_ in range(1, 15): x += np.sin(k_ * w + ph * k_) * np.exp(-.24 * k_) * (1.5 if k_ % 3 == 0 else .8)
S = np.fft.rfft(np.random.default_rng(3).standard_normal(n)) / np.sqrt(1 + (F / 2600) ** 4) * np.minimum(F / 500, 1); r = np.fft.irfft(S, n); r /= r.std()
schreib('drohne', x / x.std() + r * .22, .6)

# --- Musik: 96 s, nahtlose Schleife. Alles wird im Kreis gefaltet, so klingt der Schluss in den Anfang hinein.
D = 96; N = D * SR; m = np.zeros((N, 2)); T = 6.0
akk = [('d', [38, 50, 57, 62, 65, 69]), ('b', [34, 46, 53, 62, 65, 70]), ('f', [41, 53, 57, 60, 65, 69]), ('c', [36, 48, 55, 60, 64, 67]),
       ('g', [43, 50, 58, 62, 67, 70]), ('b', [34, 53, 58, 62, 65, 74]), ('d', [38, 50, 57, 62, 65, 69]), ('a', [33, 52, 57, 61, 64, 69])] * 2
strei, tief_, zupf, chor = (np.zeros((N, 2)) for _ in range(4))
for i, (_, k) in enumerate(akk):
    s0 = i * T; a = t(T + 3); h = np.minimum(a / 1.8, 1) ** 1.5 * np.where(a > T, np.exp(-(a - T) * 1.6), 1); h *= np.minimum((T + 3 - a) / .3, 1)
    st = .55 + .45 * np.sin(np.pi * ((i % 8) + 1) / 9) + (.25 if i >= 8 else 0)
    for j, no in enumerate(k[1:]):
        for v, p in ((-.07, -.7), (.06, .7), (0., 0.)):
            x = saege(hz(no + v), a) * h * (1 + .12 * np.sin(2 * np.pi * (4.6 + j * .13) * a + j)); dazu(strei, x * .10 * st, s0, p)
    dazu(tief_, (np.sin(2 * np.pi * hz(k[0]) * a) + .35 * np.sin(4 * np.pi * hz(k[0]) * a) + .12 * saege(hz(k[0]), a, 6)) * h * .5 * st, s0)
    if i >= 4:                                                      # Choraehnlicher Klang, ab der ersten Minute
        for no, p in ((k[-1] + 12, .4), (k[-2] + 12, -.4)):
            x = saege(hz(no), a + 1.3e-4 * np.sin(2 * np.pi * 5.1 * a) * np.minimum(a / 2, 1), 10) * h; dazu(chor, x * .10 * st, s0, p)
    if i >= 2:                                                      # Glitzernde Einzeltoene
        for q in range(12):
            if rng.random() < .28: continue
            no = k[1 + (q * 2 + i) % 5] + 12 + 12 * (q % 4 == 3); b = t(1.6)
            x = (np.sin(2 * np.pi * hz(no) * b) + .3 * np.sin(4 * np.pi * hz(no) * b) * np.exp(-b * 5)) * np.exp(-b * 3.4) * np.minimum(b / .004, 1)
            for e in range(4): dazu(zupf, x * .11 * .5 ** e * st, s0 + q * .5 + e * .75, (.8 if (q + e) % 2 else -.8) * .8)
melodie = [(48, 74, 3), (51, 77, 3), (54, 76, 4), (58, 74, 2), (60, 72, 5), (66, 72, 3), (69, 76, 3), (72, 79, 4.5), (77, 77, 1), (78, 74, 5.5), (84, 74, 3), (87, 77, 3), (90, 76, 5.5)]
horn = np.zeros((N, 2))
for s0, no, l in melodie:                                            # Ruhige Hornlinie in der zweiten Haelfte
    a = t(l + 1.2); h = np.minimum(a / .35, 1) * np.where(a > l, np.exp(-(a - l) * 4), 1); f = hz(no - 12)
    x = sum(np.sin(2 * np.pi * f * k * a + .15 * np.sin(2 * np.pi * 5 * a) * np.minimum(a, 1)) * np.exp(-.55 * k) for k in range(1, 9)) * h; dazu(horn, x * .42, s0, -.15)
schlag = np.zeros((N, 2))
for s0 in range(48, 96, 6):
    a = t(3); dazu(schlag, (gleit(42 + 45 * np.exp(-a * 14)) * np.exp(-a * 1.9) + filt(rausch(3), 220) * np.exp(-a * 5) * 1.2) * .55, s0)
trocken = rundfilter(strei, 1500) + tief_ + rundfilter(chor, 1900) * 1.1 + zupf + rundfilter(horn, 1600) + schlag
m = abmischen(trocken, trocken - tief_ * .8)
schreib('musik_orbit', m, .82, 4)
w = m.reshape(96, SR, 2); print('Lautstaerke je 6 s:', np.round(np.sqrt((w ** 2).mean((1, 2))).reshape(16, 6).mean(1), 2)); print('Naht:', np.abs(m[0] - m[-1]).max(), 'normal:', np.abs(np.diff(m[:, 0])).max())
