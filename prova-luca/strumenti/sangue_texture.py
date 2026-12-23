"""Macchie di sangue (effetti/texture/sangue.png). Uso: python sangue_texture.py ../effetti/texture/sangue.png
Rosso: altezza del sangue, 0 fuori. Lo shader abbassa una soglia e la macchia si allarga da li. Verde: grana, per bordi e tono.
2048x1536: sopra 4 riquadri grandi da 512, in mezzo 16 piccoli da 256, sotto altre 4 pozze da 512. Tutto cio che ha un verso viaggia verso destra."""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom


def nube(n, k, s):
    a = zoom(np.random.default_rng(s).normal(0, 1, (k + 3, k + 3)), n / k, order=3)[:n, :n]
    return a / (np.abs(a).max() + 1e-6)


class Foglio:
    """Disegna a doppia misura, con i bordi mossi: nessuna goccia vera e un cerchio perfetto."""
    def __init__(self, lato, seme, mosso=.012, asp=1.0):
        self.n = lato * 2; self.r = np.random.default_rng(seme); l = np.linspace(-1, 1, self.n); self.X, self.Y = np.meshgrid(l, l); self.Y = self.Y / asp
        self.X = self.X + mosso * nube(self.n, 9, seme) + mosso * .5 * nube(self.n, 30, seme + 1); self.Y = self.Y + (mosso * nube(self.n, 9, seme + 2) + mosso * .5 * nube(self.n, 30, seme + 3)) / asp
        self.h = np.zeros((self.n, self.n)); self.asp = asp

    def goccia(self, x, y, r, ang=0., lungo=1., alto=1., coda=0.):
        """lungo: quanto e allungata. coda: punta sottile verso dove andava, da 0 a 1."""
        c, s = np.cos(ang), np.sin(ang); g = r * (lungo * (1 + coda * 1.6) + 1.5); n = self.n
        i0, i1 = [int(np.clip((v + 1) / 2 * n, 0, n)) for v in (x - g, x + g)]; j0, j1 = [int(np.clip((v * self.asp + 1) / 2 * n, 0, n)) for v in (y - g, y + g)]
        if i1 <= i0 or j1 <= j0: return
        X, Y = self.X[j0:j1, i0:i1] - x, self.Y[j0:j1, i0:i1] - y; u = (X * c + Y * s) / r; v = (-X * s + Y * c) / r
        l = np.where(u > 0, lungo * (1 + coda * 1.6), lungo); t = np.clip(u / l, 0, 1); d = np.sqrt((u / l) ** 2 + (v / np.maximum(1 - coda * .92 * t ** 1.15, .06)) ** 2)
        self.h[j0:j1, i0:i1] = np.maximum(self.h[j0:j1, i0:i1], np.clip(1 - d, 0, 1) ** .5 * alto)

    def esce(self):
        n = self.n; b = np.maximum(np.abs(np.linspace(-1, 1, n))[None], np.abs(np.linspace(-1, 1, n))[:, None]); h = np.clip(self.h, 0, 1) * (1 - np.clip((b - .94) / .04, 0, 1))
        return h.reshape(n // 2, 2, n // 2, 2).mean((1, 3))


def ventaglio(seme, largo, quante, forte):
    """Uscita del proiettile: le gocce partono da un punto solo e si aprono. Vicino fitte, lontano rade, piccole e allungate."""
    f = Foglio(512, seme, .006); r = f.r; x0 = -1.12
    for i in range(quante):
        d = .22 + 1.75 * r.beta(1.15, 2.1); a = r.normal(0, largo) * (1.25 - .3 * d); g = np.exp(r.normal(0, .62)) * .0105 * (1.35 - .42 * d); g = min(g, .034)
        f.goccia(x0 + np.cos(a) * d, np.sin(a) * d, g, a + r.normal(0, .05), 1.2 + d * r.uniform(.5, 1.9), r.uniform(.45, 1), r.uniform(.2, .9))
    for i in range(forte):   # i filamenti che restano uniti
        d = r.uniform(.28, .95); a = r.normal(0, largo * .55); f.goccia(x0 + np.cos(a) * d, np.sin(a) * d, r.uniform(.013, .030), a, r.uniform(4, 9), 1, .8)
        for k in range(3): e = d + r.uniform(.16, .5); f.goccia(x0 + np.cos(a) * e, np.sin(a) * e, r.uniform(.006, .013), a, r.uniform(1.5, 3.5), .9, .6)
    return f.esce()


def raggiera(seme):
    f = Foglio(512, seme, .008); r = f.r
    for i in range(420):
        d = .10 + .85 * r.beta(1.2, 1.9); a = r.uniform(0, 2 * np.pi); a += .22 * np.sin(5 * a + seme); g = min(np.exp(r.normal(0, .6)) * .010 * (1.3 - .7 * d), .03)
        f.goccia(np.cos(a) * d, np.sin(a) * d, g, a, 1.1 + d * r.uniform(.6, 2.6), r.uniform(.45, 1), r.uniform(.2, .9))
    for i in range(16): d = r.uniform(.10, .45); a = r.uniform(0, 6.28); f.goccia(np.cos(a) * d, np.sin(a) * d, r.uniform(.014, .034), a, r.uniform(2, 5), 1, .8)
    return f.esce()


def _stesa(f, macchie, soglia, seme, grana=.16):
    """Somma di cumuli morbidi: dove si toccano si fondono, come un liquido."""
    q = np.zeros_like(f.h)
    for x, y, s, k in macchie: q += k * np.exp(-((f.X - x) ** 2 + (f.Y - y) ** 2) / (2 * s * s))
    q = q / q.max() * (1 + grana * nube(f.n, 10, seme + 7) + .07 * nube(f.n, 30, seme + 8)); f.h = np.clip((q - soglia) / (1 - soglia), 0, 1) ** .75


def _briciole(f, n, da, a, grandi=.020):
    for i in range(n): g = f.r.uniform(0, 6.28); d = f.r.uniform(da, a); f.goccia(np.cos(g) * d, np.sin(g) * d, f.r.uniform(.008, grandi), g, f.r.uniform(1, 1.6), .4)


def pozza(seme):
    """Si allarga per lobi, come l'acqua che trova la strada."""
    f = Foglio(512, seme, .07); r = f.r; m = [(0, 0, .26, 1)]
    for i in range(11): a = r.uniform(0, 6.28); d = r.uniform(.22, .62); m.append((np.cos(a) * d, np.sin(a) * d, r.uniform(.09, .20), .60))
    _stesa(f, m, .17, seme); _briciole(f, 9, .55, .80); return f.esce()


def pozza_lunga(seme):
    """Il pavimento pende: la pozza si allunga, storta, con un dito che va piu avanti."""
    f = Foglio(512, seme, .10); r = f.r; m = []; y = 0
    for i in range(9): x = -.62 + .13 * i; y += r.normal(0, .055); m.append((x, y, .15 * (1 - .05 * i) * r.uniform(.75, 1.2), .95 - .06 * i))
    for i in range(6): x = r.uniform(-.5, .3); m.append((x, r.choice([-1, 1]) * r.uniform(.14, .26), r.uniform(.05, .10), .5))
    for k in range(7): m.append((.44 + .05 * k, y + .03 * np.sin(k), .062 - .004 * k, .40 - .02 * k))
    _stesa(f, m, .17, seme, .16); _briciole(f, 7, .60, .85); return f.esce()


def pozza_piena(seme):
    """Compatta, bordo quasi liscio con poche rientranze: tanto sangue in un punto solo."""
    f = Foglio(512, seme, .06); r = f.r; m = [(0, 0, .36, 1)]
    for i in range(7): a = r.uniform(0, 6.28); m.append((np.cos(a) * .36, np.sin(a) * .36, r.uniform(.14, .22), .38))
    _stesa(f, m, .24, seme, .09); _briciole(f, 5, .78, .88, .014); return f.esce()


def pozza_rotta(seme):
    """Chiazze vicine che si sono toccate solo in parte, con isole e buchi asciutti."""
    f = Foglio(512, seme, .08); r = f.r; m = []
    for i in range(17): a = r.uniform(0, 6.28); d = .70 * np.sqrt(r.uniform(0, 1)); m.append((np.cos(a) * d, np.sin(a) * d, r.uniform(.07, .17) * (1.15 - .4 * d), r.uniform(.6, 1)))
    _stesa(f, m, .30, seme, .34); _briciole(f, 26, .45, .88, .030); return f.esce()


def pozza_rivolo(seme):
    """Una pozza da cui scappa un rivolo sottile che gira, si assottiglia e finisce."""
    f = Foglio(512, seme, .07); r = f.r; m = [(-.30, -.12, .22, 1)]; x, y, d = -.12, .0, .55
    for i in range(8): a = r.uniform(0, 6.28); e = r.uniform(.15, .36); m.append((-.30 + np.cos(a) * e, -.12 + np.sin(a) * e, r.uniform(.07, .15), .62))
    for k in range(22): x += .042 * np.cos(d); y += .042 * np.sin(d); d = d * .92 + r.normal(0, .26); m.append((x, y, .044 * (1 - .022 * k) * r.uniform(.8, 1.3), .42 - .009 * k))
    _stesa(f, m, .16, seme, .14); _briciole(f, 10, .5, .85); return f.esce()


def tonda(seme, punte, attorno, corpo=.60):
    """Goccia caduta da ferma: bordo dentellato, qualche schizzo intorno se cadeva veloce."""
    f = Foglio(256, seme, .05); r = f.r; f.goccia(0, 0, corpo)
    for i in range(punte): a = 6.283 * (i + r.uniform(-.35, .35)) / max(punte, 1); d = corpo * r.uniform(.78, .92); f.goccia(np.cos(a) * d, np.sin(a) * d, corpo * r.uniform(.07, .20), a, r.uniform(1.0, 1.7), .7, .35)
    for i in range(attorno): a = r.uniform(0, 6.28); d = corpo * r.uniform(1.15, 1.6); f.goccia(np.cos(a) * d, np.sin(a) * d, r.uniform(.015, .05), a, r.uniform(1, 2), .7, .4)
    return f.esce()


def obliqua(seme, asp, stacco):
    """Goccia arrivata di striscio: pancia dietro, coda e goccioline davanti. Il disegno e schiacciato, lo raddrizza la misura."""
    f = Foglio(256, seme, .030, asp); r = f.r; b = .82 / asp; f.goccia(-.40, 0, b * .72, 0, asp * .62, 1, .62)
    for i in range(3): f.goccia(-.25 + r.uniform(.0, .3), r.uniform(-.3, .3) * b, b * r.uniform(.14, .24), r.uniform(-.06, .06), asp * r.uniform(.9, 1.5), .8, .9)
    for i in range(stacco): x = r.uniform(.50, .88); f.goccia(x, r.normal(0, .20) * b, b * r.uniform(.05, .13), 0, asp * r.uniform(.5, .9), .8, .5)
    return f.esce()


def pioggia(seme, quante, dritta):
    f = Foglio(256, seme, .015); r = f.r
    for i in range(quante):
        x, y = np.clip(r.normal(0, .36, 2), -.88, .88); f.goccia(x, y, min(np.exp(r.normal(0, .55)) * .020, .075), r.normal(0, .10) if dritta else r.uniform(0, 6.28), r.uniform(1.4, 3.4) if dritta else r.uniform(1, 1.3), r.uniform(.4, 1), .7 if dritta else 0)
    return f.esce()


def colata(seme, quante):
    """Sul muro: schizzo in alto e colature che scendono con calma. Basso = Y positivo."""
    f = Foglio(256, seme, .02); r = f.r; f.goccia(0, -.62, .15)
    for i in range(46): a = r.uniform(0, 6.28); d = r.exponential(.17) + .04; f.goccia(np.cos(a) * d, -.60 + np.sin(a) * d * .8, min(np.exp(r.normal(0, .5)) * .022, .07), a, r.uniform(1, 2.4), r.uniform(.5, 1), .5)
    for i in range(quante):
        x = r.normal(0, .15); y0 = -.62 + r.uniform(0, .12); l = r.uniform(.35, 1.0) * (1.15 - abs(x)); w = r.uniform(.014, .026); t = np.clip((f.Y - y0) / l, 0, 1); d = np.abs(f.X - x - .02 * np.sin(f.Y * 5 + i)) / (w * (1 - .35 * t))
        q = (f.Y > y0) & (f.Y < y0 + l); f.h = np.maximum(f.h, np.where(q, np.clip(1 - d, 0, 1) ** .5 * (.86 - .68 * t), 0)); f.goccia(x + .02 * np.sin((y0 + l) * 5 + i), y0 + l, w * 1.35, 1.57, 1.5, .20)
    return f.esce()


def suola(seme):
    """Punta verso destra. Il sangue si stacca a chiazze: mancano pezzi."""
    f = Foglio(256, seme, .018); X, Y = f.X, f.Y; largo = np.where(X > .05, .30 + .05 * np.sin((X - .05) * 3), .235); forma = (np.abs(Y + .05 * np.clip(X, 0, 1)) < largo * np.sqrt(np.clip(1 - np.clip((np.abs(X + .02) - .52) / .34, 0, 1) ** 2, 0, 1))) & (np.abs(X + .02) < .86)
    zig = np.abs(((X * 6.5 + .35 * np.abs(((Y * 5) % 1) - .5)) % 1) - .5); disegno = (zig > .15) & ~((X > -.30) & (X < -.12)); h = gaussian_filter((forma & disegno).astype(float), 3) * np.clip(.66 + .50 * nube(f.n, 12, seme + 3) + .25 * nube(f.n, 40, seme + 4), .05, 1); f.h = h; return f.esce()


def striscia(seme):
    f = Foglio(256, seme, .02); r = f.r
    for i in range(34): y = r.normal(0, .20); f.goccia(r.uniform(-.55, .1), y, r.uniform(.012, .035), r.normal(0, .03), r.uniform(9, 20), r.uniform(.25, .9), .5)
    return f.esce()


grandi = [ventaglio(11, .27, 430, 9), ventaglio(12, .115, 380, 12), pozza(5), raggiera(14)]
piccole = [tonda(21, 0, 0, .74), tonda(22, 13, 5, .62), tonda(23, 19, 12, .52), tonda(24, 9, 2, .70), obliqua(25, 2.2, 3), obliqua(26, 2.2, 6), obliqua(27, 4.5, 4), obliqua(28, 4.5, 8),
           colata(29, 5), colata(30, 8), suola(31), suola(37), pioggia(33, 60, False), pioggia(34, 80, True), pioggia(35, 34, True), striscia(36)]
altre = [pozza_lunga(41), pozza_piena(42), pozza_rotta(43), pozza_rivolo(44)]
h = np.vstack([np.hstack(grandi), np.hstack(piccole[:8]), np.hstack(piccole[8:]), np.hstack(altre)]); g = np.clip(.5 + .32 * nube(2048, 90, 1)[:1536] + .25 * nube(2048, 260, 2)[:1536], 0, 1)
Image.fromarray((np.dstack([h, g, np.zeros_like(h)]) * 255).astype('uint8')).save(sys.argv[1], optimize=True)
