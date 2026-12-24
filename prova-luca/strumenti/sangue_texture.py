"""Il sangue. Uso: python sangue_texture.py ../effetti/texture   (scrive sangue.png e sangue_grana.png)
sangue.png, 4096x4096. Rosso: altezza del sangue, 0 fuori; lo shader abbassa una soglia e la macchia si allarga da li. Verde: quanto e spesso il velo.
Riquadri (stessi numeri di sangue.gd): 0-3 grandi da 1024; 12-27 medi da 512 e, negli ultimi sei, 28-51 piccoli da 256; 4-7 e 8-11 grandi. Tutto cio che ha un verso viaggia verso destra.
sangue_grana.png, 512x512, si ripete. Rosso: pori del cemento. Verde: grumi e zone dense."""
import sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom


def nube(n, k, s):
    a = zoom(np.random.default_rng(s).normal(0, 1, (k + 3, k + 3)), n / k, order=3)[:n, :n]
    return a / (np.abs(a).max() + 1e-6)


class Foglio:
    """Disegna a doppia misura, con i bordi mossi: nessuna goccia vera e un cerchio perfetto."""
    def __init__(self, lato, seme, mosso=.012, asp=1.0, k=(9, 30, 90)):
        self.n = lato * 2; self.r = np.random.default_rng(seme); l = np.linspace(-1, 1, self.n); self.X, self.Y = np.meshgrid(l, l); self.Y = self.Y / asp
        dx = sum(mosso * p * nube(self.n, q, seme + 10 * i) for i, (q, p) in enumerate(zip(k, (1, .5, .22)))); dy = sum(mosso * p * nube(self.n, q, seme + 5 + 10 * i) for i, (q, p) in enumerate(zip(k, (1, .5, .22))))
        self.X = self.X + dx; self.Y = self.Y + dy / asp; self.h = np.zeros((self.n, self.n)); self.velo = np.ones((self.n, self.n)); self.asp = asp

    def goccia(self, x, y, r, ang=0., lungo=1., alto=1., coda=0., fine=0.):
        """lungo: quanto e allungata. coda: si stringe verso dove andava, da 0 a 1. fine: sottile filo che esce davanti, in raggi."""
        c, s = np.cos(ang), np.sin(ang); g = r * (lungo * (1 + coda * 1.2) + fine + 1.5); n = self.n
        i0, i1 = [int(np.clip((v + 1) / 2 * n, 0, n)) for v in (x - g, x + g)]; j0, j1 = [int(np.clip((v * self.asp + 1) / 2 * n, 0, n)) for v in (y - g, y + g)]
        if i1 <= i0 or j1 <= j0: return
        X, Y = self.X[j0:j1, i0:i1] - x, self.Y[j0:j1, i0:i1] - y; u = (X * c + Y * s) / r; v = (-X * s + Y * c) / r
        l = np.where(u > 0, lungo * (1 + coda * 1.2), lungo); t = np.clip(u / l, 0, 1); d = np.sqrt((u / l) ** 2 + (v / np.maximum(1 - coda * .80 * t ** 1.6, .10)) ** 2); h = np.clip(1 - d, 0, 1) ** .5
        if fine > 0: t = u / (l + fine); h = np.maximum(h, np.where((t > .1) & (t < 1), np.clip(1 - np.abs(v) / (.24 * np.clip(1 - t, 0, 1) ** .7 + .03), 0, 1) ** .5 * .8, 0))
        self.h[j0:j1, i0:i1] = np.maximum(self.h[j0:j1, i0:i1], h * alto)

    def esce(self):
        n = self.n; l = np.abs(np.linspace(-1, 1, n)); m = 1 - np.clip((np.maximum(l[None], l[:, None]) - .94) / .04, 0, 1)
        return np.dstack([(np.clip(q, 0, 1) * z).reshape(n // 2, 2, n // 2, 2).mean((1, 3)) for q, z in ((self.h, m), (self.velo, 1))])


def _dita(r, quante):
    """Il sangue non esce uniforme: va a fasci. Pesi per angolo, da pescare."""
    return r.normal(0, 1, quante), np.exp(r.normal(0, .8, quante))


def _misura(r, medio, largo, massimo): return min(np.exp(r.normal(0, largo)) * medio, massimo)


def ventaglio(seme, largo, quante, forte):
    """Uscita del proiettile: migliaia di gocce da un punto solo. Vicino un velo fitto, lontano rade e piccole."""
    f = Foglio(1024, seme, .005); r = f.r; x0 = -1.05; a_, p = _dita(r, 26); p = p / p.sum()
    for i in range(quante):
        d = .14 + 1.85 * r.beta(1.05, 2.5); a = (a_[r.choice(26, p=p)] * .85 + r.normal(0, .34)) * largo * (1.25 - .3 * d); g = _misura(r, .0026 * (1.3 - .35 * d), .68, .019)
        l = 1.15 + d * r.uniform(.3, 1.7); f.goccia(x0 + np.cos(a) * d, np.sin(a) * d, g, a + r.normal(0, .07), l, r.uniform(.5, 1), r.uniform(.1, .7), r.uniform(1, 5) if r.random() < .22 else 0)
    for i in range(forte):   # i fili che restano uniti e si spezzano in fondo
        d = r.uniform(.12, .75); a = a_[r.choice(26, p=p)] * largo * .8 + r.normal(0, .02); w = r.uniform(.005, .013); f.goccia(x0 + np.cos(a) * d, np.sin(a) * d, w, a, r.uniform(5, 13), 1, .7, r.uniform(2, 8))
        e = d
        for k in range(r.integers(2, 6)): e += r.uniform(.05, .17); w *= .82; f.goccia(x0 + np.cos(a) * e, np.sin(a) * e + r.normal(0, .004), w * .8, a, r.uniform(1.5, 4), .9, .5)
    return f.esce()


def raggiera(seme):
    f = Foglio(1024, seme, .006); r = f.r; dita = r.uniform(0, 6.283, 17); p = np.exp(r.normal(0, .6, 17)); p /= p.sum()
    for i in range(2100):
        d = .05 + .88 * r.beta(1.0, 2.2); a = dita[r.choice(17, p=p)] + r.normal(0, .16) if r.random() < .7 else r.uniform(0, 6.283); g = _misura(r, .0030 * (1.25 - .5 * d), .68, .020)
        f.goccia(np.cos(a) * d, np.sin(a) * d, g, a + r.normal(0, .08), 1.1 + d * r.uniform(.3, 2.4), r.uniform(.5, 1), r.uniform(.1, .7), r.uniform(1, 5) if r.random() < .2 else 0)
    for i in range(46): d = r.uniform(.03, .40); a = dita[r.choice(17, p=p)] + r.normal(0, .06); f.goccia(np.cos(a) * d, np.sin(a) * d, r.uniform(.006, .017), a, r.uniform(2, 7), 1, .7, r.uniform(1, 7))
    return f.esce()


def _stesa(f, macchie, soglia, seme, grana=.16):
    """Somma di cumuli morbidi: dove si toccano si fondono, come un liquido. Il bordo segue le irregolarita del pavimento."""
    q = np.zeros_like(f.h)
    for x, y, s, k in macchie: q += k * np.exp(-((f.X - x) ** 2 + (f.Y - y) ** 2) / (2 * s * s))
    q = q / q.max() * (1 + grana * nube(f.n, 10, seme + 7) + grana * .55 * nube(f.n, 26, seme + 8) + grana * .22 * nube(f.n, 70, seme + 9)); f.h = np.clip((q - soglia) / (1 - soglia), 0, 1) ** .55


def _briciole(f, n, da, a, grandi=.012):
    for i in range(n * 5): g = f.r.uniform(0, 6.28); d = f.r.uniform(da, a); f.goccia(np.cos(g) * d, np.sin(g) * d, _misura(f.r, .0045, .6, grandi), g, f.r.uniform(1, 1.6), .5)


def pozza(seme):
    """Si allarga per lobi, come l'acqua che trova la strada."""
    f = Foglio(1024, seme, .06); r = f.r; m = [(0, 0, .26, 1)]
    for i in range(11): a = r.uniform(0, 6.28); d = r.uniform(.22, .62); m.append((np.cos(a) * d, np.sin(a) * d, r.uniform(.09, .20), .60))
    _stesa(f, m, .17, seme); _briciole(f, 9, .50, .85); return f.esce()


def pozza_lunga(seme):
    """Il pavimento pende: la pozza si allunga, storta, con un dito che va piu avanti."""
    f = Foglio(1024, seme, .08); r = f.r; m = []; y = 0
    for i in range(9): x = -.62 + .13 * i; y += r.normal(0, .055); m.append((x, y, .15 * (1 - .05 * i) * r.uniform(.75, 1.2), .95 - .06 * i))
    for i in range(6): x = r.uniform(-.5, .3); m.append((x, r.choice([-1, 1]) * r.uniform(.14, .26), r.uniform(.05, .10), .5))
    for k in range(7): m.append((.44 + .05 * k, y + .03 * np.sin(k), .062 - .004 * k, .40 - .02 * k))
    _stesa(f, m, .17, seme, .16); _briciole(f, 7, .55, .88); return f.esce()


def pozza_piena(seme):
    """Compatta, poche rientranze: tanto sangue in un punto solo."""
    f = Foglio(1024, seme, .05); r = f.r; m = [(0, 0, .34, 1)]
    for i in range(8): a = r.uniform(0, 6.28); m.append((np.cos(a) * .38, np.sin(a) * .38, r.uniform(.10, .21), .42))
    _stesa(f, m, .24, seme, .12); _briciole(f, 5, .72, .90, .010); return f.esce()


def pozza_rotta(seme):
    """Chiazze vicine che si sono toccate solo in parte, con isole e buchi asciutti."""
    f = Foglio(1024, seme, .07); r = f.r; m = []
    for i in range(20): a = r.uniform(0, 6.28); d = .70 * np.sqrt(r.uniform(0, 1)); m.append((np.cos(a) * d, np.sin(a) * d, r.uniform(.05, .16) * (1.15 - .4 * d), r.uniform(.6, 1)))
    _stesa(f, m, .30, seme, .34); _briciole(f, 26, .40, .90, .018); return f.esce()


def pozza_rivolo(seme):
    """Una pozza da cui scappa un rivolo sottile che gira, si assottiglia e finisce."""
    f = Foglio(1024, seme, .06); r = f.r; m = [(-.30, -.12, .22, 1)]; x, y, d = -.12, .0, .55
    for i in range(8): a = r.uniform(0, 6.28); e = r.uniform(.15, .36); m.append((-.30 + np.cos(a) * e, -.12 + np.sin(a) * e, r.uniform(.07, .15), .62))
    for k in range(22): x += .042 * np.cos(d); y += .042 * np.sin(d); d = d * .92 + r.normal(0, .26); m.append((x, y, .044 * (1 - .022 * k) * r.uniform(.8, 1.3), .42 - .009 * k))
    _stesa(f, m, .16, seme, .14); _briciole(f, 10, .5, .88); return f.esce()


def tonda(seme, punte, attorno, corpo=.60):
    """Goccia caduta dall'alto: bordo appena smerlato, qualche puntina corta e schizzetti minuscoli se cadeva veloce."""
    f = Foglio(256, seme, .085, k=(4, 9, 26)); r = f.r; f.goccia(0, 0, corpo, r.uniform(0, 3), r.uniform(1.0, 1.14))
    for i in range(punte): a = 6.283 * (i + r.uniform(-.45, .45)) / max(punte, 1); d = corpo * r.uniform(.86, .98); f.goccia(np.cos(a) * d, np.sin(a) * d, corpo * r.uniform(.03, .10), a, r.uniform(1.0, 2.2), .8, .4, r.uniform(0, 3) if r.random() < .3 else 0)
    for i in range(attorno): a = r.uniform(0, 6.28); d = corpo * (1.08 + r.exponential(.22)); f.goccia(np.cos(a) * d, np.sin(a) * d, _misura(r, .016, .5, .045), a, r.uniform(1, 2.6), .8, .4)
    return f.esce()


def obliqua(seme, asp, stacco):
    """Goccia arrivata di striscio: un ovale che finisce in un filo, e una gocciolina staccata piu avanti. Il disegno e schiacciato, lo raddrizza la misura."""
    f = Foglio(256, seme, .040, asp, k=(4, 9, 26)); r = f.r; b = .78 / asp; f.goccia(-.42, 0, b * .62, r.normal(0, .02), asp * r.uniform(.74, .98), 1, r.uniform(.30, .75), asp * r.uniform(.3, 1.1) if r.random() < .6 else 0)
    for i in range(r.integers(0, 3)): f.goccia(-.10 + r.uniform(-.2, .2), r.uniform(-.34, .34) * b, b * r.uniform(.04, .09), r.uniform(-.05, .05), asp * r.uniform(.9, 1.8), .8, .7, asp * r.uniform(0, 1.2))
    for i in range(stacco): f.goccia(r.uniform(.42, .86), r.normal(0, .10) * b, b * r.uniform(.04, .15), 0, asp * r.uniform(.5, 1.1), .8, .4)
    return f.esce()


def pioggia(seme, quante, dritta):
    """Un pugno di goccioline fini: la nebbia di sangue che si posa."""
    f = Foglio(512, seme, .012); r = f.r; c = r.normal(0, .30, (7, 2))
    for i in range(quante):
        x, y = np.clip(c[r.integers(7)] + r.normal(0, .20, 2), -.88, .88); f.goccia(x, y, _misura(r, .0085, .62, .040), r.normal(0, .13) if dritta else r.uniform(0, 6.28), r.uniform(1.3, 3.2) if dritta else r.uniform(1, 1.3), r.uniform(.5, 1), .5 if dritta else 0, r.uniform(1, 4) if dritta and r.random() < .3 else 0)
    return f.esce()


def colata(seme, quante):
    """Sul muro: schizzo in alto e colature che scendono con calma, serpeggiano e finiscono in una goccia. Basso = Y positivo."""
    f = Foglio(512, seme, .016); r = f.r
    for i in range(9): f.goccia(r.normal(0, .06), -.60 + r.normal(0, .05), r.uniform(.03, .075), r.uniform(0, 6.28), r.uniform(1, 1.8))
    for i in range(420): a = r.uniform(0, 6.28); d = r.exponential(.15) + .03; f.goccia(np.cos(a) * d, -.60 + np.sin(a) * d * .85, _misura(r, .0075, .65, .032), a, r.uniform(1, 2.6), r.uniform(.5, 1), .4, r.uniform(1, 4) if r.random() < .25 else 0)
    for i in range(quante):
        x = r.normal(0, .11); y0 = -.62 + r.uniform(0, .10); l = r.uniform(.25, 1.15) * (1.15 - abs(x)); w = r.uniform(.007, .017); y1 = min(y0 + l, .86); t = np.clip((f.Y - y0) / (y1 - y0), 0, 1); via = lambda y: x + .012 * np.sin(y * 7 + i) + .006 * np.sin(y * 19 + 2 * i)
        d = np.abs(f.X - via(f.Y)) / (w * (1 - .45 * t) * (1 + .25 * np.sin(f.Y * 31 + i))); q = (f.Y > y0) & (f.Y < y1); f.h = np.maximum(f.h, np.where(q, np.clip(1 - d, 0, 1) ** .5 * (.90 - .66 * t), 0)); f.velo = np.where(q & (d < 1.2), np.minimum(f.velo, .45 + .35 * t), f.velo)
        f.goccia(via(y1), y1, w * 1.05, 1.57, 1.9, .24)
    return f.esce()


def suola(seme):
    """Punta verso destra. Il sangue si stacca a chiazze: mancano pezzi, e dove il piede ha premuto meno resta solo un velo."""
    f = Foglio(512, seme, .014); X, Y = f.X, f.Y; largo = np.where(X > .05, .30 + .05 * np.sin((X - .05) * 3), .235); forma = (np.abs(Y + .05 * np.clip(X, 0, 1)) < largo * np.sqrt(np.clip(1 - np.clip((np.abs(X + .02) - .52) / .34, 0, 1) ** 2, 0, 1))) & (np.abs(X + .02) < .86)
    zig = np.abs(((X * 7.5 + .5 * np.abs(((Y * 6) % 1) - .5)) % 1) - .5); disegno = (zig > .17) & (np.abs(Y + .05 * np.clip(X, 0, 1)) > .018) & ~((X > -.30) & (X < -.12))
    n = nube(f.n, 7, seme + 3) + .7 * nube(f.n, 22, seme + 4) + .6 * nube(f.n, 90, seme + 5); f.h = gaussian_filter((forma & disegno).astype(float), 2.5) * np.clip(.52 + .85 * n, 0, 1); f.velo = np.clip(.45 + .5 * n, .15, .85); return f.esce()


GRANDI = [(ventaglio, 11, .30, 2300, 34), (ventaglio, 12, .125, 2000, 40), (pozza, 5), (raggiera, 14), (pozza_lunga, 41), (pozza_piena, 42), (pozza_rotta, 43), (pozza_rivolo, 44), (ventaglio, 51, .34, 2300, 26), (ventaglio, 52, .14, 1900, 32), (raggiera, 54), (pozza, 57)]
MEDI = [(colata, 29, 6), (colata, 30, 9), (colata, 61, 4), (colata, 62, 12), (suola, 31), (suola, 37), (pioggia, 33, 150, False), (pioggia, 34, 190, True), (pioggia, 35, 90, True), (pioggia, 36, 80, False)]
PICCOLI = [(tonda, 70 + i, 0, i, .74) for i in range(4)] + [(tonda, 80 + i, 9 + 3 * i, 4 + 5 * i, .60 - .03 * i) for i in range(6)] + [(obliqua, 90 + i, 2.2, i % 4) for i in range(8)] + [(obliqua, 100 + i, 4.5, 1 + i % 4) for i in range(6)]


def fai(q): return q[0](*q[1:])


def grana(n=512):
    def giro(s, seme): a = gaussian_filter(np.random.default_rng(seme).normal(0, 1, (n, n)), s, mode='wrap'); return a / a.std()
    pori = .5 + .13 * giro(1.1, 1) + .10 * giro(3, 2) + .07 * giro(9, 3) - .28 * np.clip(giro(2.2, 4) - 1.5, 0, 1); grumi = .5 + .16 * giro(20, 5) + .10 * giro(7, 6) + .05 * giro(2.5, 7)
    return np.clip(np.dstack([pori, grumi, np.zeros((n, n))]), 0, 1)


if __name__ == '__main__':
    with Pool(4) as P: tutti = P.map(fai, GRANDI + MEDI + PICCOLI, chunksize=1)
    G, M, p = tutti[:12], tutti[12:22], tutti[22:]
    M += [np.vstack([np.hstack(p[i:i + 2]), np.hstack(p[i + 2:i + 4])]) for i in range(0, 24, 4)]
    o = np.vstack([np.hstack(G[:4]), np.hstack(M[:8]), np.hstack(M[8:]), np.hstack(G[4:8]), np.hstack(G[8:])])
    for n, a in (('sangue', np.dstack([o, np.zeros(o.shape[:2])])), ('sangue_grana', grana())): Image.fromarray((a * 255 + .5).astype('uint8')).save(f'{sys.argv[1]}/{n}.png', optimize=True)
