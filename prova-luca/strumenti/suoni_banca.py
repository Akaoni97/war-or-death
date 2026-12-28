"""Suoni della Banca (caveau, allarme, sacchi), creati da zero con le risonanze di suoni_materiali.py. Nessun campione esterno.
Quello del caveau dura quanto l'apertura: i tempi sono quelli di spalanca() in mappe/mappa_banca.gd.
Uso, da prova-luca/strumenti: python suoni_banca.py ../audio/effetti [nomi separati da virgola]   (serve ffmpeg con libvorbis)"""
import os, subprocess, sys
import numpy as np
import suoni_materiali as sm
from suoni_materiali import R, n, t, filtra, rumore, somma, botta, stanza, lastra, risuona
OUT = sys.argv[1]; NOMI = sys.argv[2].split(",") if len(sys.argv) > 2 else []
S = {}
def suono(nome, picco):
    def d(f): S[nome] = (f, picco); return f
    return d
def rg(): return sm.rg

@suono("banca_caveau", -5)
def caveau():
    """Il volante gira a scatti, i perni rientrano, dieci quintali d'acciaio ruotano sul cardine e si appoggiano al muro."""
    d = 5.2; T = t(d); y = np.zeros(len(T))
    for i, q in enumerate(np.cumsum(np.linspace(.055, .085, 15))): y = y + somma(d, (.05 + q, lastra(.12, 1250 + 90 * (i % 3), 7, .03), .20), (.05 + q, botta(.05, 600, 3200, .012), .16))
    for i in range(4): y = y + somma(d, (1.06 + .035 * i, lastra(.5, 210 + 24 * i, 12, .14), .55), (1.06 + .035 * i, botta(.14, 50, 340, .05), .6))
    e = np.clip((T - 1.25) / .5, 0, 1) * np.clip((3.42 - T) / .22, 0, 1); f = 2 * np.pi * np.cumsum(47 + 6 * np.sin(2 * np.pi * .8 * T)) / R
    y += (np.sin(f) * .30 + .16 * np.sin(2.02 * f) + filtra(rumore(d), 40, 260) * .55) * e * (.8 + .2 * np.sin(2 * np.pi * 5.3 * T))
    g = 2 * np.pi * np.cumsum(236 + 60 * np.sin(2 * np.pi * .45 * T + 1) + 18 * np.sin(2 * np.pi * 27 * T)) / R; y += filtra(np.sign(np.sin(g)) * (.6 + .4 * rumore(d)), 230, 1500, 1) * e * np.sin(np.pi * np.clip((T - 1.3) / 2.1, 0, 1)) ** 2 * .11
    y += somma(d, (3.40, botta(.6, 28, 170, .30), 1.2), (3.40, lastra(1.6, 88, 22, .60), .85), (3.43, lastra(.7, 310, 12, .18), .25), (3.78, botta(.25, 40, 240, .08), .30))
    return stanza(np.tanh(y * 1.1), .30, 1.3, .8)

def campana(d, fine):
    """La campana d'allarme di una volta: il martelletto a undici colpi al secondo sul bronzo."""
    T = t(d); y = np.zeros(len(T)); q = .0
    while q < fine:
        y = y + somma(d, (q, risuona(.55, np.array([1180., 1187., 2410., 3320., 4480.]) * (1 + .002 * rg().standard_normal()), np.array([.30, .28, .16, .09, .05]), np.array([1, .7, .42, .30, .16]) * rg().uniform(.8, 1.05)), .5), (q, botta(.02, 1800, 6000, .006), .12)); q += 1 / 11. + rg().normal(0, .0022)
    return y

@suono("banca_allarme", -12)
def allarme():
    """Scatta il rele, poi la campana, che si allontana dopo qualche secondo: non copre il resto."""
    d = 7.; T = t(d); y = somma(d, (0, botta(.05, 700, 3500, .012), .5)); c = campana(d - .15, 5.6); y[n(.15):n(.15) + len(c)] += c[: len(y) - n(.15)]
    return stanza(filtra(y, 300, 5200, 1) * np.interp(T, [0, .2, 1.8, 5.6, 7], [1, 1, .85, .16, .02]), .32, 1.2, .8)

@suono("banca_allarme_corto", -15)
def corto(): return stanza(filtra(campana(1.9, 1.1), 300, 4600, 1), .35, 1.2, .8)

@suono("banca_sacco", -9)
def sacco():
    """La tela che si tende, le mazzette che scivolano, il peso sulla spalla."""
    d = 1.1; T = t(d); tela = filtra(rumore(d), 350, 2600, 1) * (np.exp(-((T - .12) / .07) ** 2) + .6 * np.exp(-((T - .42) / .06) ** 2)) * .30
    y = tela + somma(d, (.44, botta(.3, 55, 330, .09), .85))
    for q in np.sort(rg().uniform(.10, .75, 16)): y += somma(d, (q, botta(.05, 1400, 6500, .015), rg().uniform(.04, .16)))
    return stanza(y, .10, .5, .4)

@suono("banca_sacco_giu", -10)
def giu(): return stanza(somma(.9, (0, botta(.35, 45, 280, .10), 1.), (.01, filtra(rumore(.3), 400, 2400, 1) * np.exp(-t(.3) * 15), .18), (.16, botta(.2, 60, 300, .06), .35)), .14, .6, .4)

if __name__ == "__main__":
    for nome, (f, picco) in S.items():
        if NOMI and nome not in NOMI: continue
        sm.rg = np.random.default_rng(sum(map(ord, nome)) * 11); x = f(); x = x - x.mean()
        v = np.where(np.abs(x) > np.abs(x).max() * .0015)[0]; x = x[: v[-1] + 1]; k = min(len(x) // 3, n(.05)); x[-k:] *= np.linspace(1, 0, k); x = x / np.abs(x).max() * 10 ** (picco / 20)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, nome + ".ogg")], input=x.astype("<f4").tobytes(), check=True)
        print(nome, "%.2f s" % (len(x) / R), "picco %.1f dB" % (20 * np.log10(np.abs(x).max())))
