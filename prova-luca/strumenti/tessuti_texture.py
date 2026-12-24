"""Trama delle divise: due immagini che si ripetono, usate da mappe/uber.gdshader sui soldati.
stoffa.png  RG = pendenza della tela (pieghe, ripstop), BA = pendenza della cordura
attacchi.png RG = pendenza delle fettucce MOLLE, B = graffi, A = macchie e polvere
Uso, da strumenti: python tessuti_texture.py ../operatori/texture"""
import sys, os, numpy as np
from scipy.ndimage import gaussian_filter as gf, map_coordinates
from PIL import Image
N = 1024; rg = np.random.default_rng(5); Y, X = np.mgrid[0:N, 0:N].astype(float)
def onde(l, ax=1., ay=1.):
    "rumore che si ripete, macchie larghe circa l pixel"
    fy = np.fft.fftfreq(N)[:, None] * l * ay; fx = np.fft.fftfreq(N)[None] * l * ax; f2 = fx * fx + fy * fy
    n = np.fft.ifft2(np.fft.fft2(rg.standard_normal((N, N))) * f2 * np.exp(-f2 * 2)).real; return n / n.std()
def storta(a, dx, dy): return map_coordinates(a, [Y + dy, X + dx], order=1, mode="grid-wrap")
def pend(h, forza): gy, gx = [(np.roll(h, -1, a) - np.roll(h, 1, a)) / 2 for a in (0, 1)]; k = forza / np.percentile(np.hypot(gx, gy), 97); return np.clip(np.stack([gx, gy], -1) * k * .5 + .5, 0, 1)
# tela: pieghe a cresta, storte, piu ripstop a quadretti e filo
cr = lambda l, *a: 1 - np.abs(np.tanh(onde(l, *a) * 1.1))
pieghe = storta(cr(230, .8, 1.5) * 1. + cr(120, 1., 1.6) * .45, onde(200) * 16, onde(200) * 16); pieghe = gf(pieghe, 3, mode="wrap")
rip = np.maximum(np.cos(X * 2 * np.pi * 48 / N), np.cos(Y * 2 * np.pi * 48 / N)); rip = np.clip((rip - .8) / .2, 0, 1)
filo = np.sin(X * 2 * np.pi * 256 / N) * np.sin(Y * 2 * np.pi * 256 / N)
tela = pieghe * 26 + rip * .9 + filo * .22
# cordura: trama grossa a cesto e imbottitura morbida
q = N / 128; ce = np.where(((X // q + Y // q) % 2) == 0, np.sin((X % q) / q * np.pi), np.sin((Y % q) / q * np.pi)); cord = gf(ce, .8, mode="wrap") * .9 + gf(onde(120), 6, mode="wrap") * 2.2
# fettucce: 8 file per immagine, cuciture ogni sesto
p = N / 8; y = (Y % p) / p; f = np.clip(np.minimum(y - .16, .80 - y) / .035, 0, 1); pas = N / 6; x = (X % pas) / pas; cuc = np.exp(-(np.minimum(x, 1 - x) / .030) ** 2)
mol = f * (3.2 - 2.4 * cuc) + f * .35 * np.sin(Y * 2 * np.pi * 128 / N) + ce * .35 * (1 - f)
# graffi: segmenti sottili, piu fitti a gruppi
g = np.zeros((N, N)); zona = onde(300)
for _ in range(1500):
    x0, y0 = rg.uniform(0, N, 2)
    if zona[int(y0), int(x0)] < rg.uniform(-1, 1.4): continue
    a = rg.normal(.5, .7); l = rg.exponential(38) + 6; t = np.linspace(0, 1, int(l * 2)); xs = (x0 + np.cos(a) * l * t).astype(int) % N; ys = (y0 + np.sin(a) * l * t + 3 * np.sin(t * 3) * rg.normal()).astype(int) % N
    g[ys, xs] = np.maximum(g[ys, xs], np.sin(t * np.pi) * rg.uniform(.4, 1))
g = np.clip(gf(g, .7, mode="wrap") * 2.2 + np.clip(onde(26) * .5 + zona * .35 - 1.35, 0, 1), 0, 1)
mac = np.clip(.5 + .17 * (onde(420) + onde(150) * .6 + onde(40) * .35), 0, 1)
os.makedirs(sys.argv[1], exist_ok=True)
def salva(n, *c): Image.fromarray((np.dstack(c) * 255 + .5).astype("u1"), "RGBA").save(os.path.join(sys.argv[1], n), optimize=True)
salva("stoffa.png", pend(tela, .8), pend(cord, .7)); salva("attacchi.png", pend(mol, .9), g, mac)
