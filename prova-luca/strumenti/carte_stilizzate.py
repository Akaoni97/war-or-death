"""SUPERATO dalla v0.137: le immagini vere escono da carte_arte2.py. Non lanciarlo su carte/immagini, le coprirebbe.
Le immagini provvisorie delle carte di BattagliaPotenziata: un disegno semplice su fondo scuro, finche Nicholas non fa le sue.
Uso: python carte_stilizzate.py CARTELLA_USCITA   (carte/immagini)"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
L, A, K = 640, 904, 2
ROSSO, BLU, ORO, VERDE = (255, 110, 60), (110, 175, 255), (255, 196, 80), (100, 235, 135)


class Foglio:
    """Coordinate intorno al centro del disegno (320, 290)."""
    def __init__(s, col):
        s.col = col; s.im = Image.new("RGB", (L * K, A * K), (9, 10, 12)); s.luce = Image.new("RGB", s.im.size); s.d = ImageDraw.Draw(s.im)
        for i in range(-A, L, 46): s.d.line([(i * K, A * K), ((i + A) * K, 0)], fill=(15, 17, 20), width=9 * K)
        ImageDraw.Draw(s.luce).ellipse([60 * K, 40 * K, 580 * K, 540 * K], fill=tuple(int(c * .5) for c in col))
    def p(s, *xy): return [((320 + xy[i]) * K, (290 + xy[i + 1]) * K) for i in range(0, len(xy), 2)]
    def c(s, q): return tuple(int(v * q) for v in s.col)
    def poli(s, q, *xy, col=None): s.d.polygon(s.p(*xy), fill=col or s.c(q))
    def ret(s, q, x0, y0, x1, y1, r=0, col=None): s.d.rounded_rectangle(s.p(x0, y0, x1, y1), r * K, fill=col or s.c(q))
    def ova(s, q, x0, y0, x1, y1, col=None): s.d.ellipse(s.p(x0, y0, x1, y1), fill=col or s.c(q))
    def giro(s, q, r, w, x=0, y=0): s.d.ellipse(s.p(x - r, y - r, x + r, y + r), outline=s.c(q), width=w * K)
    def riga(s, q, w, *xy): s.d.line(s.p(*xy), fill=s.c(q), width=w * K, joint="curve")
    def salva(s, nome):
        v = np.clip(np.asarray(s.im, float) + np.asarray(s.luce.filter(ImageFilter.GaussianBlur(80 * K)), float) * .45, 0, 255)
        Image.fromarray(v.astype("uint8")).resize((L, A), Image.LANCZOS).save(f"{sys.argv[1]}/{nome}.jpg", quality=88)


def croce(f, x, y, r, col): f.ret(1, x - r * .32, y - r, x + r * .32, y + r, col=col); f.ret(1, x - r, y - r * .32, x + r, y + r * .32, col=col)

f = Foglio(ORO)                                         # occhio di falco: un mirino con dentro un occhio
f.giro(1, 200, 14); f.giro(.4, 170, 4)
for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)): f.riga(1, 12, a * 150, b * 150, a * 245, b * 245)
f.poli(1, *[v for t in np.linspace(0, np.pi, 40) for v in (-120 * np.cos(t), -66 * np.sin(t))], *[v for t in np.linspace(0, np.pi, 40) for v in (120 * np.cos(t), 66 * np.sin(t))]); f.ova(.12, -52, -52, 52, 52); f.ova(1, -20, -20, 20, 20)
f.salva("mira_fine")

f = Foglio(ROSSO)                                       # colpo pesante: un proiettile grosso
f.poli(1, *[v for t in np.linspace(0, np.pi, 40) for v in (-92 * np.cos(t), -70 - 170 * np.sin(t))], 92, 20, -92, 20); f.poli(.5, *[v for t in np.linspace(np.pi / 2 - .1, 0, 20) for v in (92 * np.cos(np.pi - t) * -1, -70 - 170 * np.sin(t))], 92, 20, 12, 20)
f.ret(1, -100, 30, 100, 60, col=(58, 48, 30)); f.ret(1, -92, 66, 92, 230, col=(176, 136, 62)); f.ret(1, 20, 66, 92, 230, col=(104, 78, 34)); f.ret(1, -106, 230, 106, 256, 4, col=(140, 106, 46))
f.salva("colpo_forte")

f = Foglio(ROSSO)                                       # canna lunga: la canna, il mirino e le tacche della distanza
f.ret(.75, -270, -34, 200, 10, 6); f.ret(1, 200, -48, 262, 24, 8); f.ret(.4, -270, -8, 200, 10); f.ret(.9, 120, -78, 140, -34); f.ret(.55, -270, -60, -90, 40, 10)
for i in range(6): f.riga(1 if i > 2 else .4, 10, -200 + i * 84, 120, -160 + i * 84, 150, -200 + i * 84, 180)
f.salva("canna_lunga")

f = Foglio(ORO)                                         # silenziatore: il tubo, e le onde sbarrate
f.ret(.45, -270, -22, -110, 22); f.ret(.85, -120, -58, 130, 58, 14); f.ret(.5, -120, 6, 130, 58, 14)
for i in range(4): f.ret(.3, -84 + i * 52, -58, -74 + i * 52, 58)
for r in (60, 100, 140): f.d.arc(f.p(150 - r, -r, 150 + r, r), -45, 45, fill=f.c(.35), width=12 * K)
f.riga(1, 16, 165, 130, 290, -130)
f.salva("silenziatore")

f = Foglio(VERDE)                                       # antidolorifici: il flacone e due pastiglie
f.ret(1, -100, -90, 100, 180, 26, col=(222, 128, 46)); f.ret(1, 30, -90, 100, 180, 26, col=(168, 88, 28)); f.ret(1, -84, -190, 84, -104, 12, col=(232, 234, 232)); f.ret(1, 24, -190, 84, -104, 12, col=(176, 180, 178)); f.ret(1, -100, -20, 100, 120, col=(236, 240, 234)); croce(f, 0, 50, 46, (60, 170, 90))
for x, y in ((160, 170), (-190, 190)): f.ova(1, x - 40, y - 24, x + 40, y + 24, col=(236, 240, 234)); f.riga(.5, 5, x - 2, y - 22, x + 2, y + 22)
f.salva("pastiglie")

f = Foglio(VERDE)                                       # kit chirurgico: la valigetta e il bisturi
f.ret(1, -60, -170, 60, -100, 18, col=(120, 124, 122)); f.ret(1, -38, -148, 38, -100, 8, col=(14, 18, 16)); f.ret(1, -220, -110, 220, 170, 26, col=(206, 60, 52)); f.ret(1, -220, 40, 220, 170, 26, col=(158, 42, 38)); croce(f, 0, 30, 82, (240, 242, 238))
f.poli(1, -250, 232, -110, 206, -110, 236, col=(214, 222, 226)); f.ret(1, -110, 206, 150, 236, 8, col=(120, 128, 134))
f.salva("chirurgico")

f = Foglio(BLU)                                         # elmetto
f.poli(.75, *[v for t in np.linspace(0, np.pi, 50) for v in (-190 * np.cos(t), 40 - 220 * np.sin(t))]); f.poli(.45, *[v for t in np.linspace(np.pi / 2, np.pi, 26) for v in (-190 * np.cos(t), 40 - 220 * np.sin(t))], 20, 40)
f.ret(1, -226, 34, 226, 74, 18); f.riga(.5, 14, -160, 74, -110, 190, 0, 222, 110, 190, 160, 74); f.ret(.9, -34, 204, 34, 240, 8)
f.salva("elmetto")

f = Foglio(ORO)                                         # scarponi
f.poli(.62, -120, -190, 40, -190, 46, 0, 170, 50, 214, 110, 214, 150, -120, 150); f.poli(.42, -120, -190, -50, -190, -50, 150, -120, 150); f.ret(1, -136, 150, 226, 196, 10); f.ret(.9, -132, -214, 52, -178, 12)
for i in range(5): f.riga(1, 11, -10, -150 + i * 38, 52 + i * 3, -136 + i * 38)
for i in range(7): f.ret(.35, -120 + i * 50, 196, -92 + i * 50, 212)
f.salva("scarponi")

f = Foglio((255, 120, 100))                             # razione: la scatoletta con la forchetta
f.ret(1, -150, -80, 110, 170, 8, col=(196, 62, 50)); f.ret(1, 20, -80, 110, 170, 8, col=(146, 42, 36)); f.ret(1, -150, -10, 110, 100, col=(236, 226, 204)); f.ova(1, -150, -120, 110, -44, col=(196, 200, 204)); f.ova(1, -126, -108, 86, -56, col=(140, 84, 50)); f.ova(1, -150, 146, 110, 200, col=(150, 154, 158))
f.ret(1, 172, -40, 192, 200, 8, col=(206, 210, 214))
for i in range(3): f.ret(1, 148 + i * 27, -170, 160 + i * 27, -60, 5, col=(206, 210, 214))
f.ret(1, 148, -70, 214, -36, 14, col=(206, 210, 214)); f.poli(1, -70, 45, -20, 10, 30, 45, -20, 80, col=(196, 62, 50))
f.salva("razione")

f = Foglio(ORO)                                         # bibita: la lattina col fulmine
f.ret(1, -96, -190, 96, 200, 30, col=(40, 92, 170)); f.ret(1, 34, -190, 96, 200, 30, col=(26, 60, 118)); f.ova(1, -84, -222, 84, -170, col=(196, 202, 208)); f.ova(1, -30, -208, 30, -186, col=(90, 96, 104)); f.ova(1, -84, 176, 84, 222, col=(140, 146, 152))
f.poli(1, 30, -130, -56, 20, -4, 20, -30, 140, 60, -20, 8, -20)
f.salva("bibita")

f = Foglio((115, 225, 235))                             # nastro e attrezzi: il rotolo e la chiave
f.ova(.55, -200, -170, 110, 140); f.ova(.8, -200, -190, 110, 120); f.ova(.35, -120, -110, 30, 40); f.ova(.06, -106, -96, 16, 26); f.poli(.8, 80, 0, 232, 40, 232, 88, 60, 66)
f.riga(1, 40, -150, 230, 130, 160); f.ova(1, 96, 100, 206, 210); f.poli(1, 160, 150, 250, 100, 250, 160, col=(12, 16, 18)); f.ova(1, -206, 186, -120, 272); f.ova(.06, -182, 210, -144, 248)
f.salva("nastro")
