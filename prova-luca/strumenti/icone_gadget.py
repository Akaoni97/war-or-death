"""Gli stemmi di gadget e giubbotti (interfaccia/icone_gadget/*.png), con la tela di icone_morti.py. Uso: python strumenti/icone_gadget.py [cartella]"""
import math, os, sys
from icone_morti import Tela, BUIO
CHIARO, FERRO, FERRO2, ORO, ARANCIO, ROSSO, VERDE, CREMA, BLU = (236, 236, 226), (168, 178, 190), (104, 114, 128), (255, 204, 92), (255, 142, 48), (255, 70, 50), (120, 255, 130), (226, 204, 156), (96, 132, 176)


def sveglia(t):
    t.l(FERRO, 2.6, (46, 24), (56, 5)); t.l(FERRO2, 4, (16, 24), (19, 14), (43, 14), (46, 24)); t.r(CREMA, 7, 22, 57, 55, 6); t.r(BUIO, 12, 27, 52, 41, 3)
    for x, k in ((14, "abcdef"), (23.5, "afgcd"), (34.5, "abcdef"), (44, "fgbc")):
        S = {'a': ((0, 0), (5, 0)), 'b': ((5, 0), (5, 4.6)), 'c': ((5, 4.6), (5, 9.2)), 'd': ((0, 9.2), (5, 9.2)), 'e': ((0, 4.6), (0, 9.2)), 'f': ((0, 0), (0, 4.6)), 'g': ((0, 4.6), (5, 4.6))}
        for s in k: t.l(ROSSO, 1.7, *[(x + a, 29.4 + b) for a, b in S[s]])
    t.o(ROSSO, 31.8, 32, 1); t.o(ROSSO, 31.8, 36.4, 1)
    for i in range(4): t.l(BUIO, 1.5, (13, 45 + i * 2.5), (30, 45 + i * 2.5))
    t.o(ARANCIO, 38, 48.5, 4); t.o(ARANCIO, 48, 48.5, 4)
def torretta(t):
    t.l(FERRO2, 4.5, (30, 38), (11, 60)); t.l(FERRO2, 4.5, (30, 38), (30, 60)); t.l(FERRO2, 4.5, (30, 38), (49, 60)); t.r(FERRO, 23, 34, 37, 41, 2)
    t.r(FERRO, 36, 17, 60, 21, 1.5); t.r(FERRO, 36, 25, 60, 29, 1.5); t.r(FERRO2, 40, 15, 49, 31, 2); t.r((132, 146, 92), 10, 12, 41, 35, 5); t.r((92, 104, 62), 5, 17, 14, 32, 3); t.r(ARANCIO, 5, 22, 14, 26, 1); t.o(BUIO, 30, 22, 6.4); t.o(ROSSO, 30, 22, 3.8); t.o((255, 190, 170), 28.8, 20.8, 1.2); t.l(FERRO, 1.8, (16, 12), (13, 3))
def adrenalina(t):
    a = math.radians(-45); c, s = math.cos(a), math.sin(a); R = lambda *q: [(32 + x * c - y * s, 32 + x * s + y * c) for x, y in q]
    t.p(FERRO, *R((-36, -.9), (-22, -1.6), (-22, 1.6), (-36, .9))); t.p(FERRO2, *R((-23, -4.5), (-17, -4.5), (-17, 4.5), (-23, 4.5))); t.p(CHIARO, *R((-17, -8), (15, -8), (15, 8), (-17, 8))); t.p(ARANCIO, *R((-14, -5), (4, -5), (4, 5), (-14, 5)))
    for x in (-9, -4, 1, 6, 11): t.p(BUIO, *R((x, -8), (x + 1.4, -8), (x + 1.4, -3), (x, -3)))
    t.p(FERRO2, *R((15, -11), (19, -11), (19, 11), (15, 11))); t.p(FERRO, *R((19, -3), (29, -3), (29, 3), (19, 3))); t.p(FERRO2, *R((28, -8), (32, -8), (32, 8), (28, 8)))
    t.p(ORO, (47, 38), (37, 51), (44, 51), (40, 62), (55, 47), (47, 47), (53, 38))
def _giubbotto(t, c, o, pesante):
    t.p(o, (13, 10), (23, 6), (27, 16), (37, 16), (41, 6), (51, 10), (50, 24), (54, 32), (53, 58), (11, 58), (10, 32), (14, 24)); t.p(c, (16, 13), (22, 10), (25, 20), (39, 20), (42, 10), (48, 13), (47, 26), (50, 33), (49, 54), (15, 54), (14, 33), (17, 26))
    for y in (27, 32) if not pesante else (): t.l(o, 1.8, (18, y), (46, y))
    if pesante: t.r(FERRO, 20, 24, 44, 43, 3); t.r(CHIARO, 23, 27, 41, 29.5, 1); t.r(FERRO2, 20, 38, 44, 43, 2); t.r(o, 4, 14, 13, 30, 4); t.r(o, 51, 14, 60, 30, 4)
    for x in (18, 28, 38): t.r(o, x, 45, x + 8, 53, 1.5); t.l(CHIARO, 1.2, (x + 2, 48), (x + 6, 48))
def leggero(t): _giubbotto(t, BLU, (58, 82, 116), False)
def pesante(t): _giubbotto(t, (124, 134, 88), (74, 82, 50), True)

if __name__ == "__main__":
    dove = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "interfaccia", "icone_gadget"); os.makedirs(dove, exist_ok=True)
    for f in (sveglia, torretta, adrenalina, leggero, pesante): t = Tela(); f(t); t.salva(f.__name__, dove)
