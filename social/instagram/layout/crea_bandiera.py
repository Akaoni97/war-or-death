#!/usr/bin/env python3
"""WAR OR DEATH - la bandiera sulla lamiera, con la scritta fatta dalla raffica.

  python3 crea_bandiera.py                                       (il post fissato in alto)
  python3 crea_bandiera.py --righe "UPDATE" "V0.200" --sotto "NEW MAP" --sotto2 "OUT NOW" --nome bandiera_v0200
  python3 crea_bandiera.py --prova 1.2 4.9 5.2 9                 (solo fermi immagine)

12 secondi in loop: le raffiche scrivono la scritta, silenzio, un colpo di cecchino e
le lettere escono roventi dalla lamiera. Una o due righe, massimo 8 lettere per riga.
"""
import argparse

from motore import *

TOT, COLPO = 12.0, 5.0
PY, PH = 900, 690          # fascia di lamiera dove si scrive
CX = 570


class Raffica:
    def __init__(self, righe, sotto, sotto2):
        self.rng = np.random.default_rng(11)
        self.sotto = (sotto, sotto2)
        self.base = lamiera()
        self.band = Bandiera()
        s = min([fit(r, FS, 230, 790) for r in righe] + [200 if len(righe) > 1 else 230])
        yc = (176, 382) if len(righe) > 1 else (279,)
        m = [tmask(W, PH, [(CX, y, r, FS, s, "mm")]) for r, y in zip(righe, yc)]
        self.LM = np.maximum.reduce(m)
        parole = [p for q in m for p in self._parole(q)]
        self.G, self.G2 = cv2.GaussianBlur(self.LM, (0, 0), 16), cv2.GaussianBlur(self.LM, (0, 0), 48)
        # fori: ogni parola ha la sua raffica, lunga quanto i suoi fori
        punti = [self._punti(q) for q in parole]
        n = sum(map(len, punti))
        libero = 4.0 - .3 * (len(punti) - 1)
        self.finestre, self.fori, t = [], [], .35
        for g in punti:
            d = libero * len(g) / n
            self.finestre.append((t, t + d))
            self.fori += [(t + d * i / len(g), x, y, self.rng.uniform(5.4, 8.2), int(self.rng.integers(0, 12))) for i, (x, y) in enumerate(g)]
            t += d + .3
        self.stampo = [self._foro(k) for k in range(12)]
        piana = self.base[PY:PY + PH]
        self.cur, self.heat = piana.copy(), np.zeros((PH, W), np.float32)
        o1 = np.clip(cv2.GaussianBlur(self.LM, (0, 0), 30) * 1.5, 0, 1)
        o2 = np.clip(cv2.GaussianBlur(cv2.dilate(self.LM, np.ones((15, 15))), (0, 0), 9), 0, 1)
        self.piena = emb(piana * (1 - .42 * o1 - .25 * o2)[..., None], self.LM, (226, 220, 200), 17, wear=.22)
        self.fumo = np.zeros((H // 4, W // 4), np.float32)
        self.sc, self.bo, self.k = [], [], 0
        self.bossolo = self._bossolo()
        self.bocca = np.exp(-(((xx - 540) / 620) ** 2 + ((yy - 1960) / 760) ** 2))[..., None]
        self.r = np.hypot(xx - CX, yy - (PY + 280))

    @staticmethod
    def _parole(m):
        """separa le parole di una riga dallo spazio piu largo delle lettere"""
        c = np.where(m.max(0) > .5)[0]
        t = [c[0]] + [(c[i] + c[i + 1]) // 2 for i in np.where(np.diff(c) > 38)[0]] + [c[-1] + 1]
        r = []
        for a, b in zip(t, t[1:]):
            q = np.zeros_like(m)
            q[:, a:b] = m[:, a:b]
            r.append(q)
        return r

    def _punti(self, m, r=20):
        e = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5)
        c = np.argwhere(e > 5)
        g, o = {}, []
        for y, x in c[self.rng.permutation(len(c))]:
            k = (int(x // r), int(y // r))
            if any((x - a) ** 2 + (y - b) ** 2 < r * r for i in (-1, 0, 1) for j in (-1, 0, 1) for a, b in g.get((k[0] + i, k[1] + j), [])):
                continue
            g.setdefault(k, []).append((x, y))
            o.append((x, y))
        return sorted(o, key=lambda p: p[0] + self.rng.normal(0, 26))

    @staticmethod
    def _foro(k):
        y, x = (np.mgrid[0:64, 0:64] - 32) / 8.
        an = np.arctan2(y, x)
        d = np.hypot(x, y) / (1 + .12 * np.sin(3 * an + k) + .09 * np.sin(5 * an + 2 * k) + .06 * np.sin(9 * an))
        return (np.clip((1 - d) * 5, 0, 1), np.exp(-((d - 1.32) / .24) ** 2), np.clip(-(x * .5 + y * .85) / np.maximum(d, .1), -1, 1),
                np.clip((2.1 - d) * 1.6, 0, 1) * np.clip((d - .95) * 6, 0, 1) * (.6 + .4 * np.sin(11 * an + k)), np.exp(-(d / 2.5) ** 2))

    def _buca(self, x, y, r, k):
        n = int(64 * r / 8)
        n += n % 2
        x0, y0 = int(x - n / 2), int(y - n / 2)
        if x0 < 0 or y0 < 0 or x0 + n > W or y0 + n > PH:
            return
        c, rm, l, b, so = [cv2.resize(q.astype(np.float32), (n, n))[..., None] for q in self.stampo[k]]
        R = (slice(y0, y0 + n), slice(x0, x0 + n))
        p = self.cur[R] * (1 - .38 * so)
        p = p * (1 - .7 * b) + np.array((176, 170, 150)) * .7 * b
        p = p + rm * np.where(l > 0, 120 * l, 70 * l)
        self.cur[R] = np.clip(p * (1 - c) + np.array((7, 6, 5)) * c, 0, 255)
        self.heat[R] = np.maximum(self.heat[R], np.clip(rm * 1.1 + c * .55, 0, 1)[..., 0])

    @staticmethod
    def _bossolo():
        a, b = 92, 26
        m = poly(a, b, [(2, 2), (8, 2), (8, 4), (66, 4), (74, 7), (90, 7), (90, 19), (74, 19), (66, 22), (8, 22), (8, 24), (2, 24)])
        v = (np.mgrid[0:b, 0:a][0] - b / 2) / (b / 2)
        c = np.array((214, 160, 70)) * (.35 + np.exp(-((v + .38) / .3) ** 2) + .25 * np.exp(-((v - .6) / .2) ** 2))[..., None]
        c[:, 8:11] *= .45
        c[:, 86:] *= .35
        return np.dstack([np.clip(c, 0, 255), m * 255]).astype(np.float32)

    def _scintille(self, x, y, n, v, vita=(.2, .6), sz=2):
        r = self.rng
        for _ in range(n):
            a, q = r.uniform(0, 6.28), v * r.uniform(.25, 1)
            self.sc.append([x, y, q * math.cos(a), q * math.sin(a) - v * .25, r.uniform(*vita), 0, sz * r.uniform(.6, 1.3)])

    def fotogramma(self, i):
        r, t, dt, u = self.rng, i / FPS, 1 / FPS, i / FPS - COLPO
        colpi = []
        while self.k < len(self.fori) and self.fori[self.k][0] <= t:
            _, x, y, d, k = self.fori[self.k]
            self._buca(x, y, d, k)
            colpi.append((x, y + PY))
            self.k += 1
        for x, y in colpi:
            self._scintille(x, y, 5, 520)
            a, b = min(int(y / 4), H // 4 - 1), min(int(x / 4), W // 4 - 1)
            cv2.circle(self.fumo, (b, a), 4, min(1., float(self.fumo[a, b]) + .35), -1)
        if colpi and i % 2 == 0:
            self.bo.append([r.uniform(560, 1010), 2010, r.uniform(-420, 160), -r.uniform(900, 1500), r.uniform(0, 6.28), r.uniform(-14, 14), r.uniform(.75, 1.35)])
        if abs(u) < dt * .51:
            c = np.argwhere(self.LM > .5)
            for y, x in c[r.integers(0, len(c), 420)]:
                self._scintille(x, y + PY, 1, 1500, (.4, 1.5), 3)
        # la lamiera
        pc = (self.cur if u < 0 else self.piena).copy()
        if u < 0:
            h = np.clip(self.heat, 0, 1)
            pc += caldo(h) * np.clip(h * 1.5, 0, 1)[..., None]
            if u > -.55:
                pc += np.array((255, 90, 20)) * (self.G * ((u + .55) / .55) ** 2 * .55)[..., None]
        else:
            k = math.exp(-u / .85)
            a = (self.LM * min(1, k * 1.25))[..., None]
            pc = pc * (1 - a) + caldo(np.clip(self.LM * (.25 + .95 * k), 0, 1)) * a
            g = (u - 2.9) / .75
            if 0 < g < 1:
                pc += (255 * np.exp(-((xx[:PH] + yy[:PH] * .45 - (-200 + 1700 * g)) / 46) ** 2) * self.LM * .75)[..., None]
        self.heat *= math.exp(-dt / .28)
        o = self.base.copy()
        P = slice(PY, PY + PH)
        o[P] = pc
        self.band.disegna(o, t)
        if u >= 0:
            k = math.exp(-u / .8)
            o[P] += ((self.G * .9 + self.G2 * 1.3) * k)[..., None] * np.array((255, 120, 34))
            o[P] += (self.G2 * (.10 + .05 * math.sin(t * 2.6)))[..., None] * np.array((255, 150, 70)) * min(1, u)
        # fumo
        self.fumo = cv2.GaussianBlur(np.roll(self.fumo, -1, 0), (0, 0), 1.5) * .965
        self.fumo[-2:] = 0
        s = .5 * np.clip(cv2.resize(self.fumo, (W, H)) * (.75 + .5 * fbm(W, H, 31)), 0, 1)[..., None]
        o = o * (1 - s) + np.array((120, 112, 96)) * s
        # traccianti e scintille
        ad = np.zeros((H // 2, W // 2), np.float32)
        for q, x, y in [(f[0], f[1], f[2] + PY) for f in self.fori[self.k:self.k + 6] if f[0] - t < .075] + [(t, a, b) for a, b in colpi]:
            p = 1 - (q - t) / .075
            sx, sy, q0 = 540 + (x - 540) * .35, 2000, max(0, p - .42)
            A = (int((sx + (x - sx) * q0) / 2), int((sy + (y - sy) * q0) / 2))
            B = (int((sx + (x - sx) * p) / 2), int((sy + (y - sy) * p) / 2))
            cv2.line(ad, A, B, 1.0, max(1, int(5 * (1 - .6 * p))), cv2.LINE_AA)
        for x, y in colpi:
            cv2.circle(ad, (int(x / 2), int(y / 2)), int(r.integers(5, 9)), 1.0, -1, cv2.LINE_AA)
        vive = []
        for q in self.sc:
            q[5] += dt
            if q[5] > q[4]:
                continue
            x, y = q[0], q[1]
            q[0] += q[2] * dt
            q[1] += q[3] * dt
            q[3] += 1500 * dt
            q[2] *= .975
            cv2.line(ad, (int(x / 2), int(y / 2)), (int(q[0] / 2), int(q[1] / 2)), float(1 - q[5] / q[4]), max(1, int(q[6] * .7)), cv2.LINE_AA)
            vive.append(q)
        self.sc = vive
        if ad.max() > 0:
            o += cv2.resize(ad + cv2.GaussianBlur(ad, (0, 0), 2.2) * .8, (W, H))[..., None] * np.array((255, 214, 140))
            o += cv2.resize(cv2.GaussianBlur(ad, (0, 0), 11), (W, H))[..., None] * np.array((255, 120, 30)) * 1.5
        if colpi:
            o = o * (1 + .16 * self.bocca) + self.bocca * np.array((255, 150, 60)) * r.uniform(.22, .42)
        # bossoli
        giro = []
        for q in self.bo:
            q[0] += q[2] * dt
            q[1] += q[3] * dt
            q[3] += 2900 * dt
            q[4] += q[5] * dt
            if q[1] > 2060:
                continue
            M = cv2.getRotationMatrix2D((46, 13), math.degrees(q[4]), q[6])
            M[:, 2] += (34, 67)
            b = cv2.warpAffine(self.bossolo, M, (160, 160))
            x0, y0 = int(q[0] - 80), int(q[1] - 80)
            a0, a1, b0, b1 = max(0, -x0), min(160, W - x0), max(0, -y0), min(160, H - y0)
            if a1 > a0 and b1 > b0:
                R = (slice(y0 + b0, y0 + b1), slice(x0 + a0, x0 + a1))
                z = b[b0:b1, a0:a1]
                o[R] = o[R] * (1 - z[..., 3:] / 255) + z[..., :3] * z[..., 3:] / 255
            giro.append(q)
        self.bo = giro
        if 0 <= u < .7:
            o += (np.exp(-((self.r - 60 - 2300 * u) / (16 + 60 * u)) ** 2) * (1 - u / .7) * .55)[..., None] * np.array((255, 190, 120))
        if 0 <= u < .2:
            k = 1 - u / .2
            o = o + (np.array((255, 226, 176)) - o).clip(0) * (k * .95 * np.exp(-(self.r / (620 + 500 * k)) ** 2))[..., None]
        im = immagine(o)
        if self.sotto[0]:
            put(im, lettere(self.sotto[0], FC, 82, AMB, 7, 800), CX, 1424, cut(6.5, .17, t))
        if self.sotto[1]:
            put(im, lettere(self.sotto[1], FC, 62, BONE, 8, 800), CX, 1504, cut(6.75, .17, t))
        a = 34 * (1 - u / .6) ** 2 if 0 <= u < .6 else 7 if 0 <= t - 6.65 < .12 else 5 if colpi else 0
        im = im.convert("RGB")
        if a:
            z = 1 + 2 * a / 1000
            im = im.transform((W, H), Image.AFFINE, (1 / z, 0, r.uniform(-a, a) + W * (1 - 1 / z) / 2, 0, 1 / z, r.uniform(-a, a) + H * (1 - 1 / z) / 2), Image.BILINEAR)
        return im

    def audio(self, musica, da):
        r = np.random.default_rng(5)
        m = np.zeros((int(TOT * SR), 2), np.float32)

        def s(n):
            return norma(leggi(AUDIO / f"armi/{n}.ogg"))

        sp, ri = [s("sparo_pesante_1"), s("sparo_pesante_2")], [s(f"rimbalzo_{q}") for q in range(1, 6)]
        bo = [s("bossoli_pesante_1"), s("bossoli_pesante_2")]
        for a, b in self.finestre:
            for j, t in enumerate(np.arange(a, b, 1 / 15)):
                somma(m, sp[j % 2], t, .34 * r.uniform(.85, 1))
                if j % 4 == 1:
                    somma(m, ri[int(r.integers(0, 5))], t + .03, .13)
            somma(m, s("coda_pesante_capannone"), b, .35)
            somma(m, bo[0], b + .1, .3)
        somma(m, bo[1], 4.0, .35)
        somma(m, s("ricarica_cecchino"), 4.05, .55)
        somma(m, s("sparo_cecchino_1"), COLPO, .95)
        somma(m, s("coda_cecchino_monte"), COLPO + .03, .6)
        somma(m, boato(38, 1.6), COLPO, .9)
        somma(m, clang(), 6.62, .3)
        x = norma(leggi(AUDIO / musica, da, TOT - COLPO))
        e = np.arange(len(x)) / SR
        somma(m, x * np.interp(e, [0, .3, 1.2, 5.9, 6.95], [0, .25, .6, .6, 0])[:, None], COLPO)
        w = np.convolve(np.random.default_rng(2).normal(0, 1, len(m)), np.ones(160) / 160, "same")
        somma(m, norma(np.stack([w, w], 1)), 0, .1)
        return m


if __name__ == "__main__":
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--righe", nargs="+", default=["WAR OR", "DEATH"])
    a.add_argument("--sotto", default="TURN-BASED SQUAD TACTICS")
    a.add_argument("--sotto2", default="IN DEVELOPMENT FOR PC")
    a.add_argument("--musica", default="Siege_of_the_Hilltop.mp3")
    a.add_argument("--da", type=float, default=44)
    a.add_argument("--nome", default="bandiera_war_or_death")
    a.add_argument("--uscita", type=Path, default=QUI / "uscite")
    a.add_argument("--prova", nargs="+", type=float)
    a = a.parse_args()
    if len(a.righe) > 2:
        raise SystemExit("Al massimo due righe")
    v = Raffica([x.upper() for x in a.righe], a.sotto.upper(), a.sotto2.upper())
    a.uscita.mkdir(parents=True, exist_ok=True)
    n = int(TOT * FPS)
    if a.prova:
        voglio = {round(x * FPS) for x in a.prova}
        for i in range(max(voglio) + 1):
            im = v.fotogramma(i)
            if i in voglio:
                im.save(a.uscita / f"{a.nome}_prova_{i / FPS:.1f}s.jpg", quality=92)
        raise SystemExit
    o = Uscita(a.uscita / f"{a.nome}.mp4", v.audio(a.musica, a.da))
    for i in range(n):
        im = v.fotogramma(i)
        if i == 0:
            primo = im
        if i == round(9.2 * FPS):
            im.save(a.uscita / f"{a.nome}_copertina.jpg", quality=93)
        if i >= n - 9:                      # si richiude sul primo fotogramma
            im = Image.blend(im, primo, (i - (n - 10)) / 9.5)
        o.metti(im)
    o.chiudi()
    print("Fatto:", a.uscita / a.nome)
