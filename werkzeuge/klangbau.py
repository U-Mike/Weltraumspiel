"""Gemeinsame Bausteine fuer toene_erzeugen.py und musik_erzeugen.py: Schwingungen, Filter, Hall, Speichern."""
import subprocess
import numpy as np
SR = 44100; rng = np.random.default_rng(7)
t = lambda s: np.arange(int(s * SR)) / SR
def filt(x, tief=None, hoch=None, steil=4):
    X = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1 / SR); g = np.ones_like(f)
    if tief: g /= np.sqrt(1 + (f / tief) ** (2 * steil))
    if hoch: g *= 1 / np.sqrt(1 + (hoch / np.maximum(f, 1e-3)) ** (2 * steil))
    return np.fft.irfft(X * (g[:, None] if x.ndim > 1 else g), len(x), axis=0)
def gleit(f): return np.sin(2 * np.pi * np.cumsum(f) / SR)
def schreib(Z, n, x, laut=.9, q=5):
    x = np.asarray(x, np.float32); x = x / np.abs(x).max() * laut; k = 1 if x.ndim == 1 else 2
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', str(k), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{Z}/{n}.ogg'], input=x.tobytes(), check=True)
def aus(x, s=.02):
    n = int(s * SR); x = x.copy(); x[-n:] *= np.linspace(1, 0, n); return x
rausch = lambda s: rng.standard_normal(int(s * SR))
hz = lambda k: 440 * 2 ** ((k - 69) / 12)
def saege(f, a, n=14): return sum(np.sin(2 * np.pi * f * k * a + k * k) / k for k in range(1, n) if f * k < 9000)
def dazu(z, x, s, pan=0.):
    """Mischt x ab Sekunde s in z. Was hinten uebersteht, klingt vorn weiter: So entsteht eine nahtlose Schleife."""
    i = np.arange(len(x)) + int(s * SR); g = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]); np.add.at(z, i % len(z), x[:, None] * g)
def rundfilter(x, tief, steil=2):
    X = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / np.sqrt(1 + (f / tief) ** (2 * steil))[:, None], len(x), axis=0)
def abmischen(trocken, fuer_hall, anteil=.60, laenge=1.25):
    N = len(trocken); hall = np.zeros((N, 2)); a = t(6); hall[:len(a)] = rng.standard_normal((len(a), 2)) * np.exp(-a * laenge)[:, None]
    hall = rundfilter(hall, 3800, 1); hall /= np.sqrt((hall ** 2).sum(0))
    nass = np.fft.irfft(np.fft.rfft(fuer_hall, axis=0) * np.fft.rfft(hall, axis=0), N, axis=0)
    X = np.fft.rfft(trocken * .62 + nass * anteil, axis=0); f = np.fft.rfftfreq(N, 1 / SR); m = np.fft.irfft(X * (f / np.sqrt(f * f + 30 ** 2))[:, None], N, axis=0)
    return np.tanh(m / np.percentile(np.abs(m), 99.7))
