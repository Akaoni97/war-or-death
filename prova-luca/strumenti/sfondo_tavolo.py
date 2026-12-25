"""Carta topografica che sta sotto e intorno alle mappe: effetti/texture/sfondo_tavolo.png (si ripete senza giunte).
R = curve di livello, G = reticolo militare, B = macchie della carta. Uso: python3 strumenti/sfondo_tavolo.py"""
import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(7)
fx = np.fft.fftfreq(N) * N
q = np.hypot(*np.meshgrid(fx, fx))


def rumore(potenza, taglio):
    """Rumore periodico: il filtro in frequenza lo fa ripetere da solo."""
    s = np.fft.fft2(rng.normal(size=(N, N)))
    f = np.where(q > 0, 1 / np.maximum(q, 1) ** potenza, 0) * np.exp(-(q / taglio) ** 2)
    v = np.real(np.fft.ifft2(s * f))
    return (v - v.min()) / (v.max() - v.min())


def curve(h, passi, spessore):
    """Linea dove l'altezza passa un livello; divisa per la pendenza, cosi e larga uguale dappertutto."""
    gy, gx = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2, (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
    d = np.abs((h * passi + 0.5) % 1 - 0.5) / np.maximum(np.hypot(gx, gy) * passi, 1e-5)
    return np.clip(spessore - d + 0.5, 0, 1)


h = rumore(2.0, 26)
linee = np.maximum(curve(h, 24, 0.8) * 0.5, curve(h, 6, 1.5))
c = np.arange(N) % 256
d = np.minimum(c, 256 - c)
x, y = np.meshgrid(d, d)
fine = np.arange(N) % 64
f = np.minimum(fine, 64 - fine)
fxx, fyy = np.meshgrid(f, f)
croci = ((np.minimum(fxx, fyy) < 1) & (np.maximum(fxx, fyy) < 5)) * 0.6
reticolo = np.maximum((np.minimum(x, y) < 1) * 0.55, croci)
Image.fromarray((np.dstack([linee, reticolo, rumore(1.3, 90)]) * 255).astype(np.uint8)).save("effetti/texture/sfondo_tavolo.png", optimize=True)
