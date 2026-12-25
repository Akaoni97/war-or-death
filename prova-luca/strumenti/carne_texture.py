"""La superficie dei morti: due immagini che si ripetono, usate da operatori/morto.gdshader.
carne.png    R = dove il sangue arriva prima (schizzi e colature verso il basso), G = vene, B = lividi, A = pori e sporco
rilievo.png  RG = pendenza della pelle (rughe, pori, lembi secchi), BA = pendenza del muscolo scoperto (fibre)
Uso, da strumenti: python carne_texture.py ../operatori/texture"""
import sys, os, numpy as np
from scipy.ndimage import gaussian_filter as gf, map_coordinates, distance_transform_edt as edt
from PIL import Image
N = 1024; rg = np.random.default_rng(31); Y, X = np.mgrid[0:N, 0:N].astype(float)
def onde(l, ax=1., ay=1.):
    "rumore che si ripete, macchie larghe circa l pixel"
    fy = np.fft.fftfreq(N)[:, None] * l * ay; fx = np.fft.fftfreq(N)[None] * l * ax; f2 = fx * fx + fy * fy
    n = np.fft.ifft2(np.fft.fft2(rg.standard_normal((N, N))) * f2 * np.exp(-f2 * 2)).real; return n / n.std()
def storta(a, dx, dy): return map_coordinates(a, [Y + dy, X + dx], order=1, mode="grid-wrap")
def pend(h, forza): gy, gx = [(np.roll(h, -1, a) - np.roll(h, 1, a)) / 2 for a in (0, 1)]; k = forza / np.percentile(np.hypot(gx, gy), 97); return np.clip(np.stack([gx, gy], -1) * k * .5 + .5, 0, 1)
def gradi(a):
    "da qualunque numero a 0..1 distribuiti in modo uguale: cosi la soglia dice quanta superficie si copre"
    o = np.empty(N * N); o[np.argsort(a, axis=None)] = np.linspace(0, 1, N * N); return o.reshape(N, N)
def timbra(o, xs, ys, rs):
    "cerchietti in fila: un segno che cambia spessore"
    for x, y, r in zip(xs, ys, rs):
        q = int(r) + 2; yy, xx = np.mgrid[-q:q + 1, -q:q + 1]; m = np.clip(r - np.hypot(xx + int(x) - x, yy + int(y) - y), 0, 1); i = (yy + int(y)) % N; j = (xx + int(x)) % N; o[i, j] = np.maximum(o[i, j], m)
def liscia(n, l): return gf(rg.normal(0, 1, n), l, mode="nearest") * np.sqrt(l) * 1.9
def segni(n, lung, largo):
    "colature: nascono larghe da una chiazza, scendono storte e si assottigliano, ognuna a modo suo"
    o = np.zeros((N, N))
    for _ in range(n):
        x0, y0 = rg.uniform(0, N, 2); l = min(rg.exponential(lung) + 14, N * .55); k = int(l * 1.3) + 6; t = np.linspace(0, 1, k); w = largo * rg.uniform(.35, 1.35)
        xs = x0 + np.cumsum(liscia(k, 9)) * .10 + 5 * liscia(k, 30); rs = w * (1.5 * np.exp(-t / .10) + (1 - .62 * t ** .7)) * np.clip(1 + .32 * liscia(k, 7), .35, 1.8) * np.clip((1 - t) / .03, 0, 1) ** .5
        timbra(o, xs, y0 + l * t, np.maximum(rs, .3))
    return o
def rami(n, lung, largo):
    "vene: alberi che si dividono, sempre piu sottili"
    o = np.zeros((N, N)); coda = [(*rg.uniform(0, N, 2), rg.uniform(0, 2 * np.pi), largo * rg.uniform(.6, 1.1), lung * rg.uniform(.6, 1.3), 0) for _ in range(n)]
    while coda:
        x, y, a, w, l, g = coda.pop(); k = int(l / 1.4) + 4; an = a + liscia(k, 14) * .30 + liscia(k, 40) * .35; xs = x + np.cumsum(np.cos(an)) * 1.4; ys = y + np.cumsum(np.sin(an)) * 1.4; t = np.linspace(0, 1, k); p = np.zeros((N, N)); timbra(o, xs, ys, np.maximum(w * (1 - .45 * t), .45))
        if g < 4 and w > .8:
            for q, sg in ((rg.uniform(.35, .7), 1), (1., -1), (1., 1)): i = min(int(q * k), k - 1); coda.append((xs[i], ys[i], an[i] + sg * rg.uniform(.35, .95), w * (.55 + .12 * (q == 1.)), l * rg.uniform(.55, .85), g + 1))
    return o
def gocce(n, r0, r1):
    o = np.zeros((N, N))
    for _ in range(n):
        x, y = rg.uniform(0, N, 2); r = r0 + (r1 - r0) * rg.uniform() ** 3; q = int(r * 1.6) + 2; yy, xx = np.mgrid[-q:q + 1, -q:q + 1]; a = rg.uniform(0, np.pi); e = rg.uniform(.62, 1.)
        u = (np.cos(a) * xx + np.sin(a) * yy); v = (-np.sin(a) * xx + np.cos(a) * yy) / e; m = np.clip(r - np.hypot(u, v), 0, 1); i = (yy + int(y)) % N; j = (xx + int(x)) % N; o[i, j] = np.maximum(o[i, j], m)
    return o
# sangue: prima gli schizzi e le colature, poi le chiazze, per ultime le isole pulite. Capovolto: nel gioco la coordinata V sale verso la testa
base = onde(300) * .9 + onde(120, .55, 1.25) * .75 + onde(46, .6, 1.2) * .55 + onde(15, .7, 1.1) * .28 + onde(6) * .12
col = segni(120, 105, 5.2); goc = np.maximum(gocce(260, 1.5, 13), gocce(1300, .7, 3.4)); vic = np.minimum(edt(np.tile(col, (3, 3)) < .5)[N:2 * N, N:2 * N], edt(np.tile(goc, (3, 3)) < .5)[N:2 * N, N:2 * N])
san = gradi(base * .95 + np.maximum(col, goc) * (1.0 + .55 * onde(170)) + .5 * np.exp(-vic / 14.) + .10 * onde(4))[::-1]
zona = np.clip(.55 + .45 * onde(260), 0, 1); vene = np.clip(gf(rami(20, 260, 4.0), 1.1, mode="wrap") * 1.15, 0, 1) * (.35 + .65 * zona)
liv = np.clip(.5 + .20 * (onde(330) + onde(130) * .7 + onde(44) * .30), 0, 1)
por = np.clip(.5 + .16 * (onde(300) * .8 + onde(70) * .6 + onde(9) * .7 + onde(4) * .5), 0, 1)
# rilievo della pelle: rughe lunghe e secche, pori, lembi che si alzano
cr = lambda l, *a: 1 - np.abs(np.tanh(onde(l, *a) * 1.2))
rug = storta(cr(70, 1.7, .55) * .9 + cr(150, 1.3, .8) * 1.1, onde(140) * 14, onde(140) * 14); lem = np.clip((onde(95) + .5 * onde(30) - .75) * 6, 0, 1)
pelle = gf(rug, 1.2, mode="wrap") * 5. + onde(7) * .45 + lem * 2.2
# muscolo: fibre lungo Y, a fasci, con la membrana che le lega
fas = storta(np.sin(X * 2 * np.pi * 26 / N + 2.2 * onde(200, 1.6, .35)) * 1.3 + np.sin(X * 2 * np.pi * 88 / N + 3. * onde(120, 1.8, .4)) * .55, onde(180) * 10, onde(180) * 4)
carne = fas * 2.4 + onde(34) * .8 + np.clip(onde(60) - 1., 0, 1) * 3
os.makedirs(sys.argv[1], exist_ok=True)
def salva(n, *c): Image.fromarray((np.dstack(c) * 255 + .5).astype("u1"), "RGBA").save(os.path.join(sys.argv[1], n), optimize=True)
salva("carne.png", san, vene, liv, por); salva("rilievo.png", pend(pelle, .8), pend(carne, .9))
