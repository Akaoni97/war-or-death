"""Suoni dell'Avamposto, creati da zero con le risonanze di suoni_materiali.py: la notte in campagna col generatore, una civetta, la lamiera che sbatte. Nessun campione esterno.
Uso, da prova-luca/strumenti: python suoni_avamposto.py ../audio/effetti [nomi separati da virgola]   (serve ffmpeg con libvorbis)"""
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
@suono("amb_avamposto", media=-39)
def notte(dur=30., giunta=2.):
    """Vento basso nei campi, grilli lontani che attaccano e smettono, il diesel che gira piano. Si richiude da solo."""
    N = n(dur + giunta); T = np.arange(N) / R; k = np.hanning(n(2.)); k /= k.sum(); liscia = lambda v: np.convolve(np.pad(v, n(1.2), mode="edge"), k, "same")[n(1.2):-n(1.2)]; onda = lambda q, da: liscia(np.interp(T, np.linspace(0, dur + giunta, q), rg().uniform(da, 1, q)))
    y = filtra(rumore(dur + giunta), 60, 260) * onda(11, .25) * 1.1 + filtra(rumore(dur + giunta), 320, 900, 1) * onda(13, .05) ** 2 * .45; y /= np.sqrt((y ** 2).mean())
    giri = 24.5 * (1 + .012 * np.sin(2 * np.pi * .21 * T) + .006 * (onda(40, 0) - .5)); f = np.cumsum(giri) / R; colpo = np.exp(-(f % 1) * 7.) * (1 + .25 * np.sin(2 * np.pi * f / 4)); d = filtra(colpo * rumore(dur + giunta), 90, 520) + .9 * filtra(colpo - colpo.mean(), 40, 190); y += .55 * d / np.sqrt((d ** 2).mean())
    for f0, rit, forza in ((4150, 2.6, .050), (4620, 3.1, .036), (3890, 2.15, .028)):   # tre grilli: trilli di tre note, mai insieme
        fase = (T * rit + rg().uniform()) % 1; trillo = sum(np.exp(-((fase - .12 - .11 * i) / .030) ** 2) for i in range(3)); y += np.sin(2 * np.pi * f0 * T + 1.5 * np.sin(2 * np.pi * 31 * T)) * trillo * np.clip(onda(9, -.5), 0, 1) * forza * 6
    g = n(giunta); w = np.sqrt(np.linspace(0, 1, g)); y[:g] = y[:g] * w + y[-g:] * w[::-1]; return y[:-g]
@suono("amb_civetta", picco=-17)
def civetta():
    """Quattro note lontane, l'ultima lunga e tremolante."""
    d = 4.4; y = np.zeros(n(d))
    for q, l, f, tr in ((.1, .34, 395, 0), (1.05, .17, 402, 0), (1.32, .17, 404, 0), (1.62, 1.0, 392, .5)):
        v = t(l); e = np.sin(np.pi * v / l) ** .7 * (1 - tr * .5 * (1 + np.sin(2 * np.pi * 9.5 * v))); fase = 2 * np.pi * np.cumsum(f * (1 + .035 * np.sin(np.pi * v / l))) / R; x = e * (np.sin(fase) + .16 * np.sin(2 * fase) + .05 * np.sin(3 * fase)) + e * filtra(rumore(l), 300, 900)[:len(v)] * .05; y[n(q):n(q) + len(x)] += x
    return filtra(stanza(y, .6, 1.7, .9), 220, 1800)
@suono("amb_lamiera", picco=-16)
def lamiera():
    """Un foglio di lamiera sul tetto: il vento lo alza e lo lascia ricadere."""
    d = 3.2; colpi = [(q, lastra(.8, rg().uniform(150, 230), 22, .35), f) for q, f in ((.35, .5), (.78, .9), (1.02, .35), (1.75, .7), (1.95, .25))]
    return filtra(stanza(somma(d, *colpi, *[(q, botta(.12, 70, 420, .05), f * .5) for q, _, f in colpi], (0, filtra(rumore(d), 250, 900, 1) * np.sin(np.pi * t(d) / d) ** 2, .10)), .35, 1.1, .8), 80, 2600)
if __name__ == "__main__":
    for nome, (f, media, picco) in S.items():
        if NOMI and nome not in NOMI: continue
        sm.rg = np.random.default_rng(sum(map(ord, nome)) * 11); x = f(); x = x - x.mean()
        if media is None: v = np.where(np.abs(x) > np.abs(x).max() * .0015)[0]; x = x[: v[-1] + 1]; k = min(len(x) // 3, n(.03)); x[-k:] *= np.linspace(1, 0, k); x = x / np.abs(x).max() * 10 ** (picco / 20)
        else: x = x / np.sqrt((x ** 2).mean()) * 10 ** (media / 20)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, nome + ".ogg")], input=x.astype("<f4").tobytes(), check=True); print(nome, round(len(x) / R, 2), "s", "picco", round(20 * np.log10(np.abs(x).max()), 1))
