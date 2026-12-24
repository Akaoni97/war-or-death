"""Carta Scatto, ultimo passo: mette il soldato in corsa (carta_scatto.gd) sul fondo reso da carte_arte.py, con ombra, scia e strisce di luce.
Uso, da prova-luca: python strumenti/carta_scatto.py FONDO.png SOLDATO.png [uscita.jpg]"""
import sys, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as gf
W, H, K = 640, 904, 2   # si lavora al doppio
fo = np.asarray(Image.open(sys.argv[1]).convert("RGB").resize((W * K, H * K), 3), float) / 255
so = Image.open(sys.argv[2]).convert("RGBA"); so = so.crop(so.getbbox()); h = 462 * K; so = so.resize((round(so.width * h / so.height), h), 3)
a = np.zeros((H * K, W * K, 4)); x0, y0 = 524 * K - so.width, 34 * K;   # a destra in alto c'e l'etichetta del costo: la testa deve restare libera
a[y0:y0 + h, x0:x0 + so.width] = np.asarray(so, float) / 255
rgb, al = a[..., :3], a[..., 3:]; rg = np.random.default_rng(4); Y, X = np.mgrid[0:H * K, 0:W * K] / K
schermo = lambda b, l: 1 - (1 - b) * (1 - np.clip(l, 0, 1))
# ombra a terra, stretta sotto il piede d'appoggio
piede = y0 / K + 462; riga = al[int(piede * K) - 14 * K:int(piede * K), :, 0].max(0); cx = (np.arange(W * K) * riga).sum() / riga.sum() / K
om = .72 * np.exp(-((X - cx - 4) / 46) ** 2 - ((Y - piede + 3) / 7) ** 2) + .42 * np.exp(-((X - cx + 6) / 125) ** 2 - ((Y - piede - 2) / 15) ** 2); fo = fo * (1 - np.clip(om, 0, .85))[..., None]
# scia: la sagoma si stira all'indietro e si spegne
sc = np.zeros_like(rgb); pesi = 0
for i in range(1, 90):
    d = int(i * 2.7 * K); w = np.exp(-i / 30); sc[:, :-d] += (rgb * al)[:, d:] * w; pesi += w
sc = gf(sc / pesi, (1.2 * K, 5 * K, 0)); lu = sc.max(-1, keepdims=True); fo = schermo(fo, sc * 1.5 + lu * np.array([1.0, .55, .18]) * .9)
# strisce di luce, di lunghezza e forza diverse, piu vive vicino al corpo
st = np.zeros((H * K, W * K)); pieno = al[..., 0] > .5
for _ in range(34):
    y = rg.uniform(70, 470); r = int(y * K); q = np.flatnonzero(pieno[r])
    if not len(q): continue
    fine = q[0] / K + rg.uniform(-26, 14); l = rg.uniform(110, 420); u = np.clip((X[0] - fine + l) / l, 0, 1) * (X[0] < fine); st += np.exp(-((Y - y) / rg.uniform(.5, 1.5)) ** 2) * (u ** 1.6)[None] * rg.uniform(.25, 1)
fo = schermo(fo, (st[..., None] * .8 + gf(st, 5 * K)[..., None] * 1.6) * np.array([1.0, .66, .30]))
im = fo * (1 - al) + rgb * al
# le luci tattiche fanno alone
bl = np.clip(rgb[..., 2:] - .75, 0, 1) * (rgb[..., :1] < .35) * al; im = schermo(im, gf(bl, (6 * K, 6 * K, 0)) * np.array([.35, .75, 1.6]) * 2.2)
Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype("u1")).resize((W, H), 3).save(sys.argv[3] if len(sys.argv) > 3 else "carte/immagini/scatto.jpg", quality=92)
