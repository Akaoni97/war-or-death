"""Gli stemmi dei poteri a mana (interfaccia/icone_poteri/*.png), con la tela di icone_morti.py. Uso: python strumenti/icone_poteri.py [cartella]"""
import math, os, sys
from icone_morti import Tela, BUIO
CHIARO, FERRO, FERRO2, ORO, ARANCIO, ROSSO, VERDE, OLIVA, OLIVA2, BLU, CIELO = (236, 236, 226), (168, 178, 190), (104, 114, 128), (255, 204, 92), (255, 142, 48), (255, 70, 50), (120, 255, 130), (120, 138, 78), (80, 94, 52), (70, 120, 220), (120, 205, 255)


def stella(t, c, x, y, r, r2, n=8, a=0.0): t.p(c, *[(x + (r if k % 2 == 0 else r2) * math.cos(a + math.pi * k / n), y + (r if k % 2 == 0 else r2) * math.sin(a + math.pi * k / n)) for k in range(2 * n)])
def granata(t):
    t.o(OLIVA, 30, 38, 18, 21); t.o(OLIVA2, 34, 41, 13, 17)
    for y in (28, 37, 46): t.l(BUIO, 1.6, (14, y), (47, y))
    for x in (22, 31, 40): t.l(BUIO, 1.6, (x, 20), (x, 57))
    t.r(FERRO, 23, 9, 38, 20, 2); t.p(FERRO2, (36, 9), (54, 16), (52, 38), (47, 38), (48, 20), (36, 16)); t.o(ORO, 16, 13, 7); t.o(BUIO, 16, 13, 4)
def lancia(t):
    t.p(FERRO2, (4, 52), (18, 38), (25, 45), (11, 60)); t.p(OLIVA2, (18, 48), (27, 40), (33, 54), (26, 58))
    t.p(FERRO, (16, 40), (43, 13), (54, 24), (27, 51)); t.p(FERRO2, (22, 46), (49, 19), (54, 24), (27, 51)); t.o(BUIO, 48.5, 18.5, 6.4)
    stella(t, ARANCIO, 53, 13, 11, 5, 8, .2); stella(t, ORO, 53, 13, 6.5, 3, 8, .2); t.o(OLIVA, 34, 34, 7.5); t.o(BUIO, 34, 34, 3)
def torretta(t):
    t.l(FERRO2, 4.5, (30, 38), (11, 60)); t.l(FERRO2, 4.5, (30, 38), (30, 60)); t.l(FERRO2, 4.5, (30, 38), (49, 60)); t.r(FERRO, 23, 34, 37, 41, 2)
    t.r(FERRO, 36, 17, 60, 21, 1.5); t.r(FERRO, 36, 25, 60, 29, 1.5); t.r(FERRO2, 40, 15, 49, 31, 2); t.r((132, 146, 92), 10, 12, 41, 35, 5); t.r((92, 104, 62), 5, 17, 14, 32, 3); t.o(BUIO, 30, 22, 6.4); t.o(ROSSO, 30, 22, 3.8); t.o((255, 190, 170), 28.8, 20.8, 1.2)
def cane(t):
    for x in (16, 23, 43, 50): t.l(FERRO2, 5, (x, 40), (x - 3, 49), (x, 59))
    t.r(FERRO, 10, 24, 52, 43, 6); t.r(FERRO2, 14, 34, 48, 41, 3); t.p(FERRO, (40, 26), (44, 10), (60, 12), (62, 22), (54, 28)); t.p(FERRO2, (46, 10), (48, 2), (53, 11)); t.r(BUIO, 47, 14, 61, 20, 2); t.o(CIELO, 55, 17, 2.6); t.l(FERRO2, 3, (11, 27), (3, 18)); t.o(CIELO, 20, 29, 2.2); t.o(CIELO, 27, 29, 2.2)
def cura(t):
    t.r(CHIARO, 8, 8, 56, 56, 12); t.r((40, 190, 96), 25, 15, 39, 49, 2); t.r((40, 190, 96), 15, 25, 49, 39, 2); t.o((40, 190, 96), 11, 32, 0.1)
def spallata(t):
    for y, a, b in ((16, 3, 17), (32, 0, 13), (48, 3, 17)): t.l(ORO, 3.4, (a, y), (b, y))
    t.p((70, 104, 160), (18, 12), (34, 6), (42, 16), (42, 50), (32, 59), (18, 53)); t.p((44, 70, 116), (22, 34), (42, 30), (42, 50), (32, 59), (20, 53)); stella(t, ORO, 50, 31, 14, 6, 8, .2); stella(t, CHIARO, 50, 31, 7, 3.4, 8, .2)
def trapassa(t):
    for x in (22, 40): t.o((142, 84, 214), x, 32, 9, 22); t.o((203, 150, 255), x - 1.5, 30, 7, 19); t.o(BUIO, x, 32, 4, 5)
    t.l(ORO, 4, (1, 32), (46, 32)); t.p(ORO, (46, 25), (63, 32), (46, 39)); t.l(CHIARO, 1.4, (4, 31), (50, 31))
def sparisci(t):
    t.p((36, 42, 66), (32, 3), (50, 14), (54, 36), (58, 60), (44, 54), (32, 61), (20, 54), (6, 60), (10, 36), (14, 14)); t.p(BUIO, (32, 12), (44, 21), (44, 36), (32, 44), (20, 36), (20, 21)); t.p(CIELO, (22, 25), (30, 29), (23, 32)); t.p(CIELO, (42, 25), (34, 29), (41, 32))
    for y in (47, 53): t.l((86, 100, 150), 1.8, (17, y), (47, y))
def ordine(t):
    t.r((210, 160, 110), 14, 28, 36, 58, 6)
    for x in (17, 23.5, 30): t.r((210, 160, 110), x - 3, 24, x + 3, 40, 3); t.l((150, 104, 66), 1.2, (x + 3.1, 28), (x + 3.1, 39))
    t.r((210, 160, 110), 29, 6, 36, 38, 3.4); t.l((210, 160, 110), 7, (15, 46), (8, 36)); t.r((60, 78, 48), 14, 50, 36, 62, 2)
    for r in (12, 19): t.d.arc([(33 + 4 - r) * 10, (14 - r) * 10, (33 + 4 + r) * 10, (14 + r) * 10], -45, 45, fill=ORO, width=32)
def c4(t):
    for y, sc in ((2, 0), (14, 9), (26, 0), (38, 9), (50, 0)):
        for x in (-6, 12, 30, 48): t.r((112, 74, 58) if (x + y) % 4 else (128, 88, 68), x + sc, y, x + sc + 16, y + 10, 1)
    t.r((206, 190, 140), 14, 19, 31, 47, 2); t.r((222, 208, 160), 33, 19, 50, 47, 2)
    for y in (24, 38): t.r(BUIO, 12, y, 52, y + 5, 1)
    t.r(OLIVA2, 24, 27, 41, 39, 2); t.o(ROSSO, 32.5, 33, 4); t.o((255, 200, 180), 31.4, 31.8, 1.3); t.l(ROSSO, 1.8, (41, 30), (54, 22), (51, 12)); t.l(ORO, 1.8, (41, 35), (57, 33), (57, 20))
def sveglia(t):
    from icone_gadget import sveglia as s; s(t)


if __name__ == "__main__":
    dove = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "interfaccia", "icone_poteri"); os.makedirs(dove, exist_ok=True)
    for f in (granata, lancia, torretta, cane, cura, spallata, trapassa, sparisci, ordine, c4, sveglia): t = Tela(); f(t); t.salva(f.__name__, dove)
