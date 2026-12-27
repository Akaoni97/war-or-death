"""Suoni del Comando (partenza e ritorno della squadra, cortile), creati da zero con le risonanze di suoni_materiali.py. Nessun campione esterno.
I due del motore durano quanto la scena: i tempi sono quelli di interfaccia/comando/viaggio.gd.
Uso, da prova-luca/strumenti: python suoni_comando.py ../audio/effetti [nomi separati da virgola]   (serve ffmpeg con libvorbis)"""
import os, subprocess, sys
import numpy as np
import suoni_materiali as sm
from suoni_materiali import R, n, t, filtra, rumore, somma, botta, stanza, lastra
OUT = sys.argv[1]; NOMI = sys.argv[2].split(",") if len(sys.argv) > 2 else []
S = {}
def suono(nome, media=None, picco=None):
    def d(f): S[nome] = (f, media, picco); return f
    return d
def rg(): return sm.rg

def diesel(d, giri, forza):
    """Vecchio motore: quattro scoppi mai uguali, la lamiera che trema, l'aria che entra. giri e forza: [(secondo, valore), ...]"""
    T = t(d); g = np.interp(T, *zip(*giri)); a = np.interp(T, *zip(*forza)); f = np.cumsum(g * (1 + .01 * np.sin(2 * np.pi * 1.7 * T))) / R; k = f.astype(int); q = f % 1
    cil = np.array([1., .82, .94, .74])[k % 4] * (1 + .10 * rg().standard_normal(k.max() + 2)[k])
    scoppio = np.exp(-q * 6.) * cil; basso = filtra(scoppio, 32, 190) * 1.5; medio = filtra(scoppio * rumore(d), 180, 1400, 1) * .8; batte = filtra(np.exp(-q * 26.) * cil * rumore(d), 1300, 4200, 1) * .30
    trema = filtra(np.sin(2 * np.pi * f * 2.5) * scoppio, 90, 620) * .5; aria = filtra(rumore(d), 300, 1500, 1) * (g / 50) ** 2 * .16
    return np.tanh((basso + medio + batte + trema + aria) * a * 1.3)

@suono("comando_motore_parte", picco=-7)
def parte():
    """Il motorino gira a vuoto, il diesel prende, tiene il minimo, poi va: prima, seconda, e si allontana."""
    d = 7.; T = t(d)
    m = np.clip((T - .20) / .04, 0, 1) * np.clip((.92 - T) / .05, 0, 1); giro = (.55 + .45 * np.sin(2 * np.pi * 9.5 * T)) ; fi = 2 * np.pi * np.cumsum(190 + 34 * np.sin(2 * np.pi * 9.5 * T)) / R
    y = filtra(np.sign(np.sin(fi)) * .35 + rumore(d) * .30, 160, 1900, 1) * m * giro * .8
    y += diesel(d, [(0, 20), (.85, 18), (1.05, 46), (1.6, 26), (2.6, 25), (3.0, 36), (3.9, 54), (4.1, 37), (5.2, 56), (7, 60)], [(0, 0), (.84, 0), (.95, 1.), (1.6, .62), (2.6, .60), (3.1, .95), (3.9, 1.), (4.8, .62), (5.8, .22), (7, 0)])
    return stanza(y, .10, .5, .4)

@suono("comando_motore_torna", picco=-8)
def torna():
    """Arriva da lontano, scala, frena con un lamento di ferro, si spegne con uno scossone."""
    d = 5.2; T = t(d)
    y = diesel(d, [(0, 50), (.9, 46), (1.1, 34), (2.1, 25), (3.0, 24), (3.35, 9), (5.2, 6)], [(0, .10), (.9, .55), (1.6, .95), (2.2, .62), (3.0, .58), (3.2, .5), (3.42, 0), (5.2, 0)])
    e = np.exp(-((T - 2.05) / .20) ** 2); f = 2 * np.pi * np.cumsum(1480 - 230 * np.clip((T - 1.7) / .7, 0, 1) + 16 * np.sin(2 * np.pi * 31 * T)) / R; y += (np.sin(f) + .4 * np.sin(2.01 * f)) * e * .055
    y = y + somma(d, (3.38, botta(.3, 60, 320, .08), .42), *[(q, lastra(.4, h, 9, .12), .06) for q, h in ((3.9, 900), (4.35, 1150), (4.6, 870))]); return stanza(y, .10, .5, .4)

@suono("comando_sbarra", picco=-13)
def sbarra():
    """Il contrappeso cede, il perno cigola, la sbarra arriva in fondo."""
    d = 1.7; T = t(d); f = 2 * np.pi * np.cumsum(520 + 130 * np.sin(2 * np.pi * 1.3 * T) + 40 * np.sin(2 * np.pi * 23 * T)) / R; cig = filtra(np.sign(np.sin(f)) * (.6 + .4 * rumore(d)), 480, 2600, 1) * np.sin(np.pi * np.clip(T / 1.15, 0, 1)) ** 2 * .10
    return stanza(cig + somma(d, (.02, lastra(.5, 260, 12, .12), .5), (1.14, lastra(.6, 190, 14, .20), .8), (1.14, botta(.15, 70, 420, .05), .7)), .15, .7, .5)

@suono("comando_pianale", picco=-12)
def pianale():
    """Uno scarpone sulla lamiera del cassone, e le balestre che cedono."""
    d = .7; return stanza(somma(d, (0, botta(.2, 60, 380, .05), 1.), (.004, lastra(.5, 130, 16, .10), .45), (.09, filtra(rumore(.3), 500, 1700, 1) * np.exp(-t(.3) * 14), .07)), .10, .5, .4)

@suono("comando_fuoco", media=-33)
def fuoco(dur=14., giunta=1.5):
    """Il bidone in cortile: soffio basso e schiocchi di legna, mai a tempo. Si richiude da solo."""
    N = n(dur + giunta); d = N / R; T = np.arange(N) / R; onda = .7 + .3 * np.sin(2 * np.pi * .37 * T) * np.sin(2 * np.pi * .23 * T + 1)
    y = filtra(rumore(d)[:N], 70, 420) * onda * .30 + filtra(rumore(d)[:N], 500, 1800, 1) * onda * .05
    for q in np.sort(rg().uniform(0, dur + giunta - .1, 120)):
        l = rg().uniform(.004, .020); f = rg().uniform(900, 4200); i = int(q * R); v = np.arange(n(.05)) / R; x = np.sin(2 * np.pi * f * v) * np.exp(-v / l) * rg().standard_normal(len(v)) * rg().uniform(.1, 1.) ** 2.2 * .55; x = x[: N - i]; y[i:i + len(x)] += x
    g = n(giunta); w = np.sqrt(np.linspace(0, 1, g)); y[:g] = y[:g] * w + y[-g:] * w[::-1]; y = y[:-g]; k = 3.2 * y.std(); return k * np.tanh(y / k)   # gli schiocchi si sentono ma non spaventano

if __name__ == "__main__":
    for nome, (f, media, picco) in S.items():
        if NOMI and nome not in NOMI: continue
        sm.rg = np.random.default_rng(sum(map(ord, nome)) * 11); x = f(); x = x - x.mean()
        if media is None: v = np.where(np.abs(x) > np.abs(x).max() * .0015)[0]; x = x[: v[-1] + 1]; k = min(len(x) // 3, n(.03)); x[-k:] *= np.linspace(1, 0, k); x = x / np.abs(x).max() * 10 ** (picco / 20)
        else: x = x / np.sqrt((x ** 2).mean()) * 10 ** (media / 20)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, nome + ".ogg")], input=x.astype("<f4").tobytes(), check=True)
        print(nome, "%.2f s" % (len(x) / R), "picco %.1f dB" % (20 * np.log10(np.abs(x).max())))
