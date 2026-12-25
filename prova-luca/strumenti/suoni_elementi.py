"""Suoni di acqua, benzina e corrente, creati da zero. Nessun campione esterno.
Uso: python suoni_elementi.py CARTELLA_USCITA   (serve ffmpeg con libvorbis)"""
import sys, os, subprocess, numpy as np
from scipy.signal import butter, sosfilt
R = 44100; OUT = sys.argv[1]; rg = np.random.default_rng(7)
def n(s): return int(s * R)
def t(s): return np.arange(n(s)) / R
def filtra(x, da=None, a=None):
    if da and a: return sosfilt(butter(2, [da, a], "band", fs=R, output="sos"), x)
    return sosfilt(butter(2, da or a, "high" if da else "low", fs=R, output="sos"), x)
def rumore(s): return rg.normal(0, 1, n(s))
def giusto(x): return x / (np.abs(x).max() + 1e-9)
def bolle(dur, quante, basso, alto, forma=1.5):
    """Gocce e bolle: ognuna e un fischio cortissimo che sale mentre la bolla si chiude."""
    y = np.zeros(n(dur))
    for q in np.sort(rg.uniform(0, 1, quante) ** forma) * dur * .85:
        d = rg.uniform(.012, .06); T = t(d); f = rg.uniform(basso, alto); x = np.sin(2 * np.pi * (f * T + f * rg.uniform(.6, 2.2) * T * T / d * .5)) * np.exp(-5 * T / d) * np.minimum(1, T / .001)
        i = n(q); m = min(len(x), len(y) - i); y[i:i + m] += x[:m] * rg.uniform(.15, 1)
    return y
def inviluppo(dur, sale, cala): T = t(dur); return np.minimum(1, T / sale) * np.exp(-T / cala)
def scrosci(dur): return .6 + .4 * np.interp(t(dur), np.linspace(0, dur, int(dur * 14)), rg.uniform(0, 1, int(dur * 14)))

def acqua():   # il getto che scoppia fuori, poi lo sciacquio
    d = 1.9; e = inviluppo(d, .012, .55)
    return giusto(giusto(filtra(rumore(d), 380, 5200)) * e * scrosci(d) + .5 * giusto(filtra(rumore(d), 90, 380)) * inviluppo(d, .02, .35) + .55 * giusto(bolle(d, 150, 420, 2300)))
def benzina():   # il foro che gorgoglia: piu piena e piu lenta dell'acqua
    d = 1.6; T = t(d); glu = .5 + .5 * np.sin(2 * np.pi * (5.2 * T - .9 * T * T)) ** 3
    return giusto(giusto(filtra(rumore(d), 260, 2100)) * inviluppo(d, .03, .7) * glu + .8 * giusto(bolle(d, 60, 170, 700, 1.2)) + .25 * giusto(np.sin(2 * np.pi * 410 * T) + np.sin(2 * np.pi * 977 * T)) * np.exp(-T * 14))
def scossa():   # arco: ronzio di rete sporco piu schiocchi
    d = 1.15; T = t(d); rete = np.sign(np.sin(2 * np.pi * 50 * T)) * .4 + np.sin(2 * np.pi * 100 * T) + .6 * np.sin(2 * np.pi * 300 * T) + .5 * np.sin(2 * np.pi * 700 * T)
    s = np.zeros(n(d))
    for q in np.sort(rg.uniform(0, 1, 46) ** 1.3) * d * .8:
        k = rg.uniform(.002, .012); x = rumore(k) * np.exp(-6 * t(k) / k); i = n(q); m = min(len(x), len(s) - i); s[i:i + m] += x[:m] * rg.uniform(.3, 1)
    cancello = (np.interp(T, np.linspace(0, d, 40), rg.uniform(0, 1, 40)) > .32) * 1.0; cancello = filtra(cancello, a=300)
    return giusto(.55 * giusto(filtra(rete, 80, 6000)) * cancello * inviluppo(d, .002, .5) + giusto(filtra(s, 1500, 14000)) + .5 * giusto(filtra(rumore(d), 3000, 11000)) * cancello * inviluppo(d, .002, .3))
def sfrigola():   # acqua sulle braci
    d = 1.7; e = inviluppo(d, .05, .6); return giusto(giusto(filtra(rumore(d), 2600, 12000)) * e * scrosci(d) + .35 * giusto(bolle(d, 90, 1500, 5200)))

S = {"el_acqua": (acqua, -8), "el_benzina": (benzina, -10), "el_scossa": (scossa, -8), "el_sfrigola": (sfrigola, -12)}
for nome, (f, picco) in S.items():
    x = giusto(f()); c = n(.06); x[-c:] *= np.linspace(1, 0, c); x *= 10 ** (picco / 20); p = os.path.join(OUT, nome + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", p], input=x.astype(np.float32).tobytes(), check=True); print(p, len(x) / R)
