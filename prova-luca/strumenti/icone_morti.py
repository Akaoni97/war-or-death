"""Gli stemmi dei morti (interfaccia/icone_morti/*.png), disegnati qui con PIL. Uso: python strumenti/icone_morti.py [cartella]
Si vedono a 22 pixel accanto al nome: forme grosse, contorno scuro, occhi accesi. Misure su una tela di 64."""
import math, sys, os
from PIL import Image, ImageDraw, ImageFilter, ImageChops
K, FINE = 10, 128
PELLE, OMBRA, BUIO, OCCHIO, DENTI = (203, 150, 255), (142, 84, 214), (34, 14, 52), (255, 240, 150), (246, 238, 255)
VERDE, ARANCIO, FERRO, CAPO, ORO, ROSA = (158, 232, 70), (255, 160, 64), (150, 150, 186), (176, 78, 232), (255, 206, 84), (255, 128, 168)


class Tela:
    def __init__(s): s.i = Image.new("RGBA", (64 * K, 64 * K)); s.d = ImageDraw.Draw(s.i)
    def p(s, c, *q): s.d.polygon([(x * K, y * K) for x, y in q], fill=c)
    def o(s, c, x, y, a, b=None): b = a if b is None else b; s.d.ellipse([(x - a) * K, (y - b) * K, (x + a) * K, (y + b) * K], fill=c)
    def r(s, c, x, y, a, b, g=2): s.d.rounded_rectangle([x * K, y * K, a * K, b * K], g * K, fill=c)
    def l(s, c, w, *q):
        s.d.line([(x * K, y * K) for x, y in q], fill=c, width=int(w * K), joint="curve")
        for x, y in q: s.o(c, x, y, w / 2)
    def occhi(s, x, y, r=5.5, c=OCCHIO, storto=1.3, largo=9.5):
        for l in (-1, 1): s.o(BUIO, x + l * largo, y + l * storto, r, r * 1.08); s.o(c, x + l * largo + 0.4, y + l * storto + 0.4, r * 0.48)
    def bocca(s, x, y, a, b, n=4):
        s.r(BUIO, x - a, y - b, x + a, y + b, min(a, b) * 0.6)
        w = 2 * a / n
        for k in range(n):
            q = x - a + k * w; s.p(DENTI, (q + w * .12, y - b), (q + w * .88, y - b), (q + w * .5, y - b * .1))
            if k % 2: s.p(DENTI, (q + w * .12, y + b), (q + w * .88, y + b), (q + w * .5, y + b * .2))
    def cervello(s, x, y): s.o(BUIO, x, y, 8, 5.5); s.o(ROSA, x - 2.6, y - .4, 3.6, 3.2); s.o(ROSA, x + 2.4, y - .6, 3.6, 3.2); s.l(BUIO, .9, (x, y - 3), (x - .4, y + 2.5))
    def salva(s, nome, dove):
        a = s.i.getchannel("A"); g = a.filter(ImageFilter.MaxFilter(3))
        for _ in range(3): g = g.filter(ImageFilter.MaxFilter(17))          # il contorno
        f = Image.new("RGBA", s.i.size, (18, 5, 30, 255)); f.putalpha(g.filter(ImageFilter.GaussianBlur(4)))
        luce = Image.linear_gradient("L").resize(s.i.size).point(lambda v: int(70 * v / 255)); ombra = Image.new("RGBA", s.i.size, (20, 0, 50, 255)); ombra.putalpha(ImageChops.multiply(luce, a))
        f = Image.alpha_composite(Image.alpha_composite(f, s.i), ombra); f.resize((FINE, FINE), Image.LANCZOS).save(os.path.join(dove, nome + ".png"))


def testa(t, x=32, y=30, a=19, b=20, c=PELLE, o=OMBRA):   # cranio, zigomi e mandibola
    t.o(c, x, y - 3, a, b * .88); t.r(c, x - a * .68, y + 2, x + a * .68, y + b * 1.12, 5); t.o(o, x - a * .82, y + 5, 3, 4); t.o(o, x + a * .82, y + 5, 3, 4)
def naso(t, x=32, y=36): t.p(BUIO, (x - 2.4, y + 3), (x + 2.2, y + 3), (x, y - 1.5))
def corona(t, x, y, w, c=ORO): t.p(c, (x - w, y), (x - w * 1.12, y - 10), (x - w * .5, y - 5), (x, y - 13), (x + w * .5, y - 5), (x + w * 1.12, y - 10), (x + w, y)); t.o(CAPO, x, y - 4, 2)


def vagante(t): testa(t); t.cervello(41, 13); t.occhi(32, 29); naso(t); t.bocca(33, 47, 9, 4.5); t.l(OMBRA, 1.6, (17, 18), (25, 21)); t.l(OMBRA, 1.6, (20, 16), (19, 22)); t.l(OMBRA, 1.6, (23, 17), (22, 23))
def corridore(t):
    for y, a, b in ((18, 2, 15), (31, 0, 13), (44, 3, 15)): t.l(PELLE, 3, (a + 2, y), (b, y))
    t.p(OMBRA, (18, 54), (17, 26), (26, 9), (42, 6), (57, 20), (60, 40), (52, 56)); t.o(BUIO, 41, 34, 16, 19); testa(t, 42, 33, 13.5, 16); t.occhi(43, 32, 4.6, (255, 110, 70), .8, 6.8); t.bocca(43, 45, 7, 3.6)
def urlatore(t):
    t.p(OMBRA, (9, 58), (11, 22), (22, 6), (42, 6), (53, 22), (55, 58), (46, 52), (43, 60), (21, 60), (18, 52)); testa(t, 32, 28, 16, 21); t.occhi(32, 23, 4.8, (190, 240, 255), .6, 7.5); t.o(BUIO, 32, 44, 8.6, 12)
    for x in (27, 32, 37): t.p(DENTI, (x - 2.2, 33.2 + abs(x - 32) * .3), (x + 2.2, 33.2 + abs(x - 32) * .3), (x, 38))
def cane(t):
    t.p(OMBRA, (9, 4), (12, 30), (27, 20)); t.p(OMBRA, (55, 4), (52, 30), (37, 20)); t.p(ROSA, (13, 11), (15, 25), (22, 20)); t.p(ROSA, (51, 11), (49, 25), (42, 20))
    t.o(PELLE, 32, 28, 20, 17); t.p(PELLE, (17, 32), (47, 32), (42, 57), (22, 57)); t.occhi(32, 28, 5, (255, 110, 70), .4, 10); t.o(BUIO, 32, 40, 5.4, 3.8); t.bocca(32, 51, 10.5, 5.2, 5)
def strisciante(t):
    t.r(OMBRA, 24, 38, 40, 60, 3); t.r(PELLE, 17, 26, 45, 46, 7)
    for x, y in ((20, 12), (28, 6), (36, 8), (43, 14)): t.l(PELLE, 6.4, (x, 32), (x, y + 5)); t.p(BUIO, (x - 2.6, y + 5), (x + 2.6, y + 5), (x, y - 1.5))
    t.l(PELLE, 6.4, (43, 40), (54, 30)); t.p(BUIO, (52, 31), (56, 32), (57, 25)); t.l(OMBRA, 2, (22, 36), (40, 36)); t.p((215, 30, 60), (22, 56), (42, 56), (39, 62), (33, 58), (27, 63))
def bestione(t):
    t.o(OMBRA, 32, 58, 31, 22); t.r(PELLE, 12, 22, 52, 56, 10); t.o(PELLE, 32, 21, 15, 13); t.p(OMBRA, (15, 24), (49, 24), (46, 29), (18, 29)); t.occhi(32, 31, 4.2, OCCHIO, 0, 9); t.r(BUIO, 17, 41, 47, 50, 3)
    for x, h in ((20, 34), (28, 42), (36, 42), (44, 34)): t.p(DENTI, (x - 3, 50), (x + 3, 50), (x, h))
def vomitatore(t):
    t.r(DENTI, 17, 9, 47, 21, 2); t.o(DENTI, 22, 9, 8); t.o(DENTI, 32, 7, 9); t.o(DENTI, 42, 9, 8); testa(t, 32, 32, 18, 18); t.occhi(32, 28, 5, VERDE, 1); t.o(BUIO, 32, 42, 10, 6.5)
    t.p(VERDE, (24, 42), (40, 42), (43, 54), (40, 62), (36, 57), (32, 63), (28, 57), (23, 61), (21, 53)); t.o((220, 255, 150), 29, 49, 2.4); t.o((220, 255, 150), 35, 53, 1.6)
def gonfio(t):
    t.o(PELLE, 32, 34, 28, 26); t.o(OMBRA, 32, 58, 16, 4); t.occhi(32, 28, 4.4, ARANCIO, .5, 9); t.bocca(32, 42, 8, 3.6)
    for x, y, r in ((13, 38, 5.5), (50, 41, 6.2), (43, 14, 4.8), (19, 15, 3.6), (24, 53, 3.8)): t.o(BUIO, x, y, r + 1.2); t.o(ARANCIO, x, y, r); t.o((255, 226, 150), x - r * .3, y - r * .3, r * .42)
def corazzato(t):
    testa(t, 32, 38, 17, 18); t.p(FERRO, (10, 34), (11, 18), (22, 6), (42, 6), (53, 18), (54, 34)); t.r((92, 90, 128), 8, 29, 56, 35, 2); t.p((190, 225, 255), (14, 35), (50, 35), (47, 45), (36, 42), (31, 49), (25, 43), (17, 46)); t.occhi(32, 39, 3.8, OCCHIO, .4, 8); t.bocca(32, 52, 8, 3.4); t.l(DENTI, 1.4, (22, 12), (28, 20), (25, 26))
def macellaio(t):
    t.p(FERRO, (39, 5), (62, 11), (57, 36), (38, 31)); t.p(DENTI, (62, 11), (57, 36), (53.5, 35), (58.5, 10)); t.l((120, 70, 50), 5.5, (43, 33), (38, 55)); t.o(CAPO, 26, 34, 21, 22); t.p((116, 40, 168), (6, 38), (46, 38), (40, 57), (12, 57))
    t.occhi(26, 30, 5.6, OCCHIO, 0, 8.6); t.r(BUIO, 14, 43, 38, 51, 2)
    for x in (18, 23, 28, 33): t.l((226, 200, 255), 1.8, (x, 41), (x + 1, 53))
    corona(t, 25, 16, 12)
def vedova(t):
    t.p((120, 30, 110), (5, 62), (9, 26), (22, 12), (42, 12), (55, 26), (59, 62), (47, 54), (32, 62), (17, 54)); testa(t, 32, 34, 15, 18, (250, 222, 255), (214, 130, 220)); t.occhi(32, 33, 5.4, CAPO, .3, 7.4); naso(t, 32, 40)
    t.l(CAPO, 1.8, (24, 39), (23, 50)); t.l(CAPO, 1.8, (40, 39), (41, 48)); t.r(BUIO, 26, 47, 38, 50, 1); corona(t, 32, 18, 14)
def infetto(t): testa(t, 32, 37, 17, 18); t.p((104, 116, 78), (11, 30), (12, 17), (22, 7), (42, 7), (52, 17), (53, 30)); t.r((74, 84, 56), 9, 26, 55, 32, 2); t.o((140, 152, 104), 25, 15, 5, 2.4); t.occhi(32, 38, 5, (255, 70, 60), .6, 8.5); t.bocca(32, 50, 8, 3.8)

def carrellista(t):   # lui dietro, il carrello davanti che viene addosso
    testa(t, 41, 20, 15, 16); t.occhi(40, 19, 5, OCCHIO, .8, 7.4); t.bocca(41, 32, 7, 3); t.l(CAPO, 4.4, (28, 32), (59, 30))
    t.l(FERRO, 3.4, (57, 31), (50, 53), (16, 53)); t.p(BUIO, (3, 33), (53, 33), (47, 50), (13, 50))
    for y, a, b in ((34, 4, 53), (41.5, 8, 50), (49, 12, 47)): t.l((206, 206, 232), 3, (a, y), (b, y))
    for k in range(6): t.l((206, 206, 232), 2.6, (5 + 9.4 * k, 34), (13 + 6.6 * k, 49))
    for x in (18, 44): t.o(BUIO, x, 58, 5); t.o(FERRO, x, 58, 2.4)
def finto(t):   # un occhio chiuso, l'altro no
    testa(t, 32, 31, 20, 21); t.l(BUIO, 4.6, (16, 22), (27, 33)); t.l(BUIO, 4.6, (27, 22), (16, 33)); t.o(BUIO, 42, 28, 8.4, 9); t.o((255, 110, 70), 42.4, 28.4, 4.4); t.o((255, 240, 190), 43.4, 27.2, 1.7); naso(t, 32, 37)
    t.l(BUIO, 3.6, (20, 45), (26, 49), (36, 49), (45, 42)); [t.p(DENTI, (x - 2, 47.4), (x + 2, 47.4), (x, 52)) for x in (26, 32, 38)]; t.l(OMBRA, 1.6, (27, 13), (38, 10)); t.l(OMBRA, 1.6, (30, 9), (32, 14))
def bruciato(t):   # carbone, brace negli occhi, la testa in fiamme
    t.p((255, 96, 36), (9, 40), (5, 24), (13, 27), (13, 8), (23, 17), (30, 0), (38, 14), (48, 4), (50, 21), (59, 17), (55, 42)); t.p((255, 196, 72), (15, 38), (14, 26), (20, 29), (22, 16), (29, 22), (33, 10), (39, 23), (46, 16), (46, 30), (51, 28), (49, 40))
    testa(t, 32, 38, 17, 18, (92, 62, 96), (58, 34, 66)); t.occhi(32, 36, 6, (255, 176, 56), .6, 8.6); t.bocca(33, 51, 9, 4); t.l((255, 130, 48), 1.8, (21, 47), (25, 43), (23, 39)); t.l((255, 130, 48), 1.8, (38, 25), (42, 28), (41, 31)); t.l((255, 130, 48), 1.6, (29, 26), (26, 29))

def ospite(t):   # il gozzo piu grande della testa, con la spina sotto la pelle
    testa(t, 23, 25, 14, 17); t.occhi(23, 24, 4.4, OCCHIO, 1, 6.6); t.bocca(22, 38, 6.5, 3.6); t.o(OMBRA, 43, 40, 19); t.o(ROSA, 43, 39, 17.5); t.l((176, 40, 96), 2.6, (33, 47), (40, 51), (49, 49), (55, 41), (52, 31), (44, 28), (37, 33), (38, 41), (44, 43))
    for x, y in ((33, 47), (41, 51), (50, 48), (55, 40), (51, 31), (43, 28), (37, 34)): t.o((255, 214, 226), x, y, 2.3)
def ospite_aperto(t):   # niente testa: la spina a esse e l'uncino
    t.p(OMBRA, (8, 62), (12, 50), (24, 45), (40, 45), (52, 50), (56, 62))
    for q in (((21, 48), (12, 41), (9, 30)), ((43, 48), (52, 41), (55, 31))): t.l(DENTI, 3.4, *q)
    t.o((150, 20, 48), 32, 48, 12, 6); P = [(32, 48), (28, 40), (26, 32), (29, 24), (36, 19), (43, 18)]; t.l((214, 40, 72), 7, *P)
    for x, y in P: t.o(DENTI, x, y, 4.2)
    t.p(DENTI, (41, 11), (56, 14), (61, 27), (57, 40), (54, 28), (47, 23), (41, 24))
def cieco(t):   # funghi al posto degli occhi, testa inclinata
    testa(t, 32, 36, 16, 19); t.o((120, 90, 30), 24, 33, 5); t.o((120, 90, 30), 40, 33, 5); t.bocca(32, 51, 7.5, 4.2); CR, CA = (252, 236, 190), (222, 142, 62)
    for x, y, r, c, a in ((25, 14, 11, CA, 24), (43, 13, 9, CA, 22), (22, 29, 9, CR, 33), (42, 28, 9.5, CR, 33), (53, 23, 6, CA, 30)): t.l((226, 206, 160), r * .42, (x, y + r * .3), ((x + 32) / 2, a + r * .6)); t.d.pieslice([(x - r) * K, (y - r * .8) * K, (x + r) * K, (y + r * .9) * K], 180, 360, fill=c); t.o(BUIO, x, y + r * .06, r * .82, r * .12)
def sporoso(t):   # la gobba di vesce, e la polvere
    CR, SC = (250, 236, 196), (150, 112, 60)
    for x, y, r in ((18, 24, 13), (46, 22, 14), (32, 13, 11), (54, 38, 8), (10, 40, 8)): t.o((206, 180, 124), x, y, r + 1.2); t.o(CR, x - .6, y - .8, r); t.o(SC, x, y - r * .62, r * .24, r * .16)
    testa(t, 32, 42, 13, 16); t.occhi(32, 40, 4.2, OCCHIO, .8, 6.2); t.bocca(32, 53, 6, 3.2)
    for x, y in ((6, 12), (59, 8), (60, 54), (5, 56), (32, 1.8)): t.o(CR, x, y, 1.9)


def colosso(t):   # la montagna: braccia che escono dalla schiena, testa piccola incassata, la bocca nel ventre
    for P in (((20, 26), (13, 14), (17, 3)), ((33, 20), (36, 10), (31, 1)), ((45, 26), (54, 16), (51, 5))):
        t.l(OMBRA, 6, *P); x, y = P[2]
        for q in (-4, 0, 4): t.l(OMBRA, 2.4, (x, y + 2), (x + q, y - 2))
    t.p(PELLE, (1, 58), (4, 36), (13, 23), (26, 16), (42, 17), (53, 24), (60, 37), (63, 58), (52, 62), (47, 46), (17, 46), (12, 62)); t.r(PELLE, 14, 34, 50, 62, 7)
    t.o(OMBRA, 32, 29, 10.5, 11); t.o(BUIO, 27.6, 27, 3.8); t.o(BUIO, 36.4, 27, 3.8); t.o(OCCHIO, 28, 27.6, 2); t.o(OCCHIO, 36, 27.6, 2); t.p(OMBRA, (22, 20), (32, 26.5), (42, 20), (42, 24), (32, 28), (22, 24)); t.p(BUIO, (27, 33), (37, 33), (35, 38), (29, 38)); t.bocca(32, 51, 16, 9, 5)
def bozzo(t):   # la sacca, con uno dentro
    t.o((150, 48, 60), 32, 50, 24, 11); t.o(ARANCIO, 32, 29, 22, 26); t.o((255, 200, 104), 25, 17, 7, 6); t.o((150, 44, 44), 33, 30, 11, 12); t.o((150, 44, 44), 31, 43, 13, 9); t.occhi(33, 29, 4, OCCHIO, .4, 5)
    for x, h in ((13, 34), (22, 40), (42, 40), (51, 33)): t.p((196, 74, 86), (x - 4, 56), (x + 4, 56), (x + (2 if x < 32 else -2), h))
def mozzato(t):   # solo busto, braccia aperte e quello che pende
    t.l(OMBRA, 7, (32, 34), (12, 30), (6, 12)); t.l(OMBRA, 7, (32, 34), (52, 30), (58, 12))
    for x in (6, 58):
        for q in (-4, 0, 4): t.l(PELLE, 2.8, (x, 13), (x + q, 4))
    t.r(PELLE, 19, 30, 45, 50, 7); testa(t, 32, 18, 12, 14); t.occhi(32, 17, 4.2, OCCHIO, .8, 5.6); t.bocca(32, 28, 5.6, 3); t.p((215, 30, 60), (19, 47), (45, 47), (41, 55), (36, 50), (33, 63), (28, 52), (23, 58))


if __name__ == "__main__":
    dove = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "interfaccia", "icone_morti"); os.makedirs(dove, exist_ok=True)
    for f in (vagante, corridore, urlatore, cane, strisciante, bestione, vomitatore, gonfio, corazzato, macellaio, vedova, infetto, carrellista, finto, bruciato, ospite, ospite_aperto, cieco, sporoso, colosso, bozzo, mozzato): t = Tela(); f(t); t.salva(f.__name__, dove)
