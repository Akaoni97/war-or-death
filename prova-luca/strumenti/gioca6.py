"""GIOCA con sei riquadri, tre sopra e tre sotto, ricavato dal disegno a cinque (interfaccia/schermate/immagini/gioca5_*) senza rifare il render. Uso: python3 strumenti/gioca6.py
La fila di sotto resta com'e. Quella di sopra prende il metallo dalla fila di sotto e le cornici dai due riquadri larghi, accorciate nel mezzo; il terzo (Difendi o Muori) e il primo virato all'oro.
Lampade: luci1 = i tre di sopra, e INDIETRO nello stesso canale del primo ma piu in basso (schermata.gdshader, `settima`); luci2 = i tre di sotto. Misure in pixel di 1920x1080."""
import os, numpy as np
from PIL import Image
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../interfaccia/schermate/immagini/")
QX, QY, QW = 675, 30, 1215
SU, GIU, ALTO = 210, 556, 308; XS = [742, 1112, 1482]; LARGO = 336; LARGHI = [742, 1302]; AMPIO = 516; ORLO = 14   # attorno al riquadro: cornice e bagliore


def apri(n): return np.asarray(Image.open(D + "gioca5_%s.webp" % n)).astype(float)
def salva(a, n, **k): Image.fromarray(np.clip(a + .5, 0, 255).astype("u1")).save(D + "gioca6_%s.webp" % n, method=6, exact=True, **k)
def bordi(z):   # dove sta davvero la cornice accesa, in pixel di schermo: quella di sopra e quella di sotto non sono in fila esatta, le sposta la prospettiva
    x, y = [np.where((z > z.max() * .6).mean(q) > .35)[0] for q in (0, 1)]; return x[0] + QX, x[-1] + QX, y[0] + QY, y[-1] + QY
U, V = apri("luci1"), apri("luci2")
def isola(foto, canale, x, w, y0): z = np.zeros(foto.shape[:2]); a, b, c, d = y0 - 12 - QY, y0 + ALTO + 12 - QY, x - 12 - QX, x + w + 12 - QX; z[a:b, c:d] = foto[a:b, c:d, canale]; q = z[a:b, c:d]; e = bordi(q); return e[0] - QX + x - 12, e[1] - QX + x - 12, e[2] - QY + y0 - 12, e[3] - QY + y0 - 12
SOPRA = [isola(U, i, LARGHI[i], AMPIO, SU) for i in range(2)]; SOTTO = [isola(f, c, XS[i], LARGO, GIU) for i, (f, c) in enumerate(((U, 2), (V, 1), (V, 2)))]
DY = SOTTO[0][2] - SOPRA[0][2]   # quanto separa le due file

def fila(a, k):   # la striscia di sopra col metallo di sotto
    y0, y1, d = round((SU - ORLO - QY) * k), round((SU + ALTO + ORLO - QY) * k), round(DY * k); o = a.copy(); o[y0:y1] = a[y0 + d:y1 + d]; return o
def cornice(a, o, k, da, i):   # dal riquadro largo a quello stretto: meta sinistra e meta destra, sfumate fuori e nel mezzo
    y0, y1 = round((SU - ORLO - QY) * k), round((SU + ALTO + ORLO - QY) * k); s, d = SOPRA[da], SOTTO[i]; meta = (d[0] + d[1]) / 2; h, w = o.shape[:2]; xs = np.arange(w) / k + QX
    sx, dx = a[y0:y1, np.clip(np.arange(w) - round((d[0] - s[0]) * k), 0, w - 1)], a[y0:y1, np.clip(np.arange(w) - round((d[1] - s[1]) * k), 0, w - 1)]
    t = np.clip((xs - meta) / 60 + .5, 0, 1)[None, :, None]; m = np.clip(np.minimum(xs - (d[0] - 9), (d[1] + 9) - xs) / 6, 0, 1)[None, :, None]; o[y0:y1] = o[y0:y1] * (1 - m) + (sx * (1 - t) + dx * t) * m
def oro(a):   # solo dove c'e colore: il metallo resta metallo
    c = a[..., :3]; su, giu = c.max(-1), c.min(-1); f = np.clip(((su - giu) / np.maximum(su, 1e-6) - .35) / .25, 0, 1)[..., None]; r = a.copy(); r[..., :3] = c * (1 - f) + np.stack([su, giu + (su - giu) * .84, giu], -1) * f; return r

b = apri("base"); k = b.shape[1] / QW; o = fila(b, k); cornice(b, o, k, 0, 0); cornice(b, o, k, 1, 1); cornice(oro(b), o, k, 0, 2); salva(o, "base", quality=94)
b = apri("rilievo"); k = b.shape[1] / QW; o = fila(b, k); [cornice(b, o, k, d, i) for i, d in enumerate((0, 1, 0))]; salva(o, "rilievo", lossless=True)
y = lambda t: t - QY; o = np.zeros_like(U)
for i, (foto, canale) in enumerate(((U, 2), (V, 1), (V, 2))): z = foto[y(GIU - 40):y(GIU + ALTO + 40), :, canale]; q = y(GIU - 40) - DY; o[q:q + z.shape[0], :, i] = z   # i bagliori interi della fila di sotto, portati su
o[y(880):, :, 0] = V[y(880):, :, 0]; salva(o, "luci1", lossless=True)
salva(np.stack([U[..., 2], V[..., 1], V[..., 2]], -1), "luci2", lossless=True); print("sopra", SOPRA, "sotto", SOTTO, "fila", DY)
