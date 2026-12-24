"""Suoni dell'Ospedale, creati da zero con le risonanze di suoni_materiali.py: schegge di vetro, monitor, corridoi vuoti, interfono rotto, barella lontana. Nessun campione esterno.
Uso, da prova-luca/strumenti: python suoni_ospedale.py ../audio/effetti [nomi separati da virgola]   (serve ffmpeg con libvorbis)"""
import os, subprocess, sys
import numpy as np
import suoni_materiali as sm
from suoni_materiali import R, n, t, filtra, rumore, somma, risuona, botta, stanza, lastra, disco, grani
OUT = sys.argv[1]; NOMI = sys.argv[2].split(",") if len(sys.argv) > 2 else []
S = {}
def suono(nome, media=None, picco=None):   # media: quanto forte in media (dB); picco: il punto piu alto
    def d(f): S[nome] = (f, media, picco); return f
    return d
def rg(): return sm.rg
def vetro(base): k = np.array([1, 1.47, 2.09, 2.56, 3.31]); return somma(.16, (0, risuona(.16, base * k * rg().uniform(.96, 1.05, 5), np.array([.075, .055, .04, .03, .025]), np.array([1, .7, .6, .4, .3])), .9), (0, botta(.012, 3000, 12000, .004), .3))
def coccio():   # una scheggia che tocca e saltella
    b = rg().uniform(3100, 4700); q = rg().uniform(.035, .055); return somma(.34, (0, vetro(b), 1), (q, vetro(b * 1.04), .42), (q * 1.8, vetro(b * .98), .22), (q * 2.3, vetro(b * 1.07), .12))
for i in range(3): suono("mat_coccio_%d" % (i + 1), picco=-13)(coccio)
def nota(d, f=940.):
    T = t(d); y = np.sin(2 * np.pi * f * T) + .22 * np.sin(4 * np.pi * f * T) + .10 * np.sin(6 * np.pi * f * T); a = n(.004); y[:a] *= np.linspace(0, 1, a); return y
@suono("mat_bip", picco=-16)
def bip(): x = nota(.13); k = n(.05); x[-k:] *= np.linspace(1, 0, k) ** 2; return stanza(filtra(x, 500, 4200), .16, .5, .30)
@suono("mat_monitor_piatto", picco=-13)
def piatto():   # la linea piatta, poi il monitor muore con uno sfrigolio
    x = nota(1.5); x *= np.interp(t(1.5), [0, 1.15, 1.32, 1.5], [1, 1, .35, 0]); T = t(1.5); x = np.sin(2 * np.pi * np.cumsum(940 * np.interp(T, [0, 1.15, 1.5], [1, 1, .62])) / R) * np.abs(np.interp(T, [0, .004, 1.15, 1.35, 1.5], [0, 1, 1, .4, 0])) * .8 + .2 * x
    return stanza(somma(1.7, (0, filtra(x, 500, 4200), 1), (1.12, filtra(rumore(.25), 1800, 9000) * (rg().uniform(0, 1, n(.25)) > .97) * 5 * np.exp(-t(.25) * 9), .5)), .16, .5, .3)
@suono("amb_ospedale", media=-39)
def corridoi(dur=28., giunta=2.):
    """Aria che passa nelle condotte, ronzio dell'impianto, un'eco di stanze vuote. Si richiude da solo."""
    N = n(dur + giunta); T = np.arange(N) / R; onda = lambda lento, da: np.interp(T, np.linspace(0, dur + giunta, lento), rg().uniform(da, 1, lento)); k = np.hanning(n(2.)); k /= k.sum(); liscia = lambda v: np.convolve(np.pad(v, n(1.2), mode="edge"), k, "same")[n(1.2):n(1.2) + N]
    y = filtra(rumore(dur + giunta), 42, 170) * liscia(onda(13, .55)) * 1.2 + filtra(rumore(dur + giunta), 210, 330, 1) * liscia(onda(17, .1)) * .35 + filtra(rumore(dur + giunta), 600, 820, 1) * liscia(onda(19, .0)) ** 2 * .10
    y = y / np.sqrt((y ** 2).mean()); y += (.30 * np.sin(2 * np.pi * 100 * T) + .13 * np.sin(2 * np.pi * 200 * T + 1) + .07 * np.sin(2 * np.pi * 300 * T + 2)) * (.75 + .25 * liscia(onda(9, .2)))
    g = n(giunta); w = np.sqrt(np.linspace(0, 1, g)); y[:g] = y[:g] * w + y[-g:] * w[::-1]; return y[:-g]
@suono("amb_interfono", picco=-18)
def interfono():
    """Il din-don degli annunci: l'altoparlante e rotto, il nastro rallenta, poi nessuno parla."""
    d = 4.6; T = t(d); giri = 1 + .010 * np.sin(2 * np.pi * 1.1 * T) + .004 * np.sin(2 * np.pi * 6.3 * T) - .05 * np.clip((T - 1.6) / 1.5, 0, 1); y = np.zeros(len(T))
    for q, f in ((.35, 659.3), (1.15, 523.3)): v = T - q; e = np.where(v > 0, np.exp(-np.clip(v, 0, 9) * 1.9) * np.clip(v / .008, 0, 1), 0); fase = 2 * np.pi * np.cumsum(f * giri) / R; y += e * (np.sin(fase) + .35 * np.sin(2 * fase) + .16 * np.sin(3.01 * fase))
    buchi = 1 - .85 * np.convolve((rg().uniform(0, 1, len(T)) > 1 - 5.5 / R).astype(float), np.hanning(n(.07)), "same").clip(0, 1); y = np.tanh(2.4 * filtra(y * buchi, 480, 2900)) / 1.2
    fruscio = filtra(rumore(d), 900, 3600) * np.interp(T, [0, .05, .30, .5, 3.0, 3.2, 3.35, d], [.0, .5, .5, .12, .10, .45, 0, 0]) * .16; return filtra(stanza(y + fruscio, .55, 1.6, 1.2), 300, 2600)
@suono("amb_carrello", picco=-16)
def carrello():
    """Una barella che scorre da sola in fondo al corridoio e si ferma contro il muro."""
    d = 3.4; T = t(d); ruote = sum(filtra(rumore(d), f, f * 1.5, 1) * k for f, k in ((180, .9), (520, .35), (1400, .10))) * np.interp(T, [0, .5, 1.7, 1.95, 2.0, d], [0, .5, 1, .8, 0, 0]) * (.75 + .25 * np.sin(2 * np.pi * (4.1 * T + .35 * T ** 2)))
    trema = somma(d, *[(q, lastra(.30, rg().uniform(420, 900), 12, .16), rg().uniform(.10, .34) * min(1, q / 1.2)) for q in np.sort(rg().uniform(.25, 1.9, 15))]); cigola = np.sin(2 * np.pi * np.cumsum(1180 + 60 * np.sin(2 * np.pi * 2.2 * T)) / R) * np.clip(np.sin(2 * np.pi * 2.2 * T), 0, 1) ** 3 * np.interp(T, [0, .4, 1.8, 1.95, d], [0, .10, .16, 0, 0])
    return filtra(stanza(somma(d, (0, ruote / np.abs(ruote).max(), .35), (0, trema, .8), (0, cigola, .5), (1.95, lastra(1.0, 190, 26, .7), .95), (1.95, botta(.2, 60, 300, .08), .8), (2.16, lastra(.5, 330, 16, .3), .3)), .75, 1.9, 1.3), 70, 2100)
if __name__ == "__main__":
    for nome, (f, media, picco) in S.items():
        if NOMI and nome not in NOMI: continue
        sm.rg = np.random.default_rng(sum(map(ord, nome)) * 11); x = f(); x = x - x.mean()
        if media is None: v = np.where(np.abs(x) > np.abs(x).max() * .0015)[0]; x = x[: v[-1] + 1]; k = min(len(x) // 3, n(.03)); x[-k:] *= np.linspace(1, 0, k); x = x / np.abs(x).max() * 10 ** (picco / 20)
        else: x = x / np.sqrt((x ** 2).mean()) * 10 ** (media / 20)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, nome + ".ogg")], input=x.astype("<f4").tobytes(), check=True); print(nome, round(len(x) / R, 2), "s")
