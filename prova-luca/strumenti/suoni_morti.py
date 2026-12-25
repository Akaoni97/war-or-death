"""Voci e mestieri dei morti nuovi (v0.71), create da zero con la gola finta di suoni_zombie.py: nessun campione esterno.
Uso: python suoni_morti.py CARTELLA_USCITA [nuovi]   (serve ffmpeg con libvorbis)"""
from suoni_zombie import *
def rumore(N, da, a, o=2): return filtra(rg.normal(0, 1, N), da, a, o)
def colpo(y, quando, dur, da, a, forza, cala=5):
    d = n(dur); i = n(quando); d = min(d, len(y) - i); y[i:i + d] += forza * rumore(d, da, a) * np.exp(-cala * np.arange(d) / d)
def tonfo(y, quando, hz, dur, forza):
    d = min(n(dur), len(y) - n(quando)); t = np.arange(d) / R; i = n(quando); y[i:i + d] += forza * np.sin(2 * np.pi * np.cumsum(hz * (1 + 1.6 * np.exp(-t * 28))) / R) * np.exp(-5 * t / dur)
def bolle(y, da, a, quante, forza, basso=180, alto=900):
    """Gocce e bolle: un fischietto corto che sale."""
    for q in rg.uniform(da, a, quante):
        d = n(rg.uniform(.015, .06)); i = n(q); d = min(d, len(y) - i)
        if d < 40: continue
        t = np.arange(d) / R; f = rg.uniform(basso, alto); y[i:i + d] += forza * rg.uniform(.3, 1) * np.sin(2 * np.pi * (f * t + f * 5 * t * t)) * np.sin(np.pi * np.arange(d) / d) ** 2
def norma(y): return y / (np.abs(y).max() + 1e-9)
def voce(dur, tono, forma, forza, da, a, gracchia=.6, fiato=.25): N = n(dur); return norma(busto(bocca(gola(N, tono * curva(N, forma), gracchia, fiato) * curva(N, forza) * lento(N, 26, .14), tra(da, a))))

def cane(alto):
    """Due latrati rotti e i denti che schioccano."""
    y = np.zeros(n(1.05))
    for q, k in ((0, 1.), (.34, .85)): v = voce(.26, 250 * alto, [(0, .7), (.18, 1.5), (1, .55)], [(0, 0), (.06, 1), (.45, .7), (1, 0)], O, A, .75, .5); i = n(q); y[i:i + len(v)] += k * np.tanh(v * 2.2)
    colpo(y, .30, .02, 1200, 5000, .8); colpo(y, .63, .02, 1200, 5000, .8); r = voce(.5, 78 * alto, [(0, 1), (1, .7)], [(0, 0), (.2, 1), (1, 0)], E, O, .85, .4); y[n(.5):n(.5) + len(r)] += .5 * r; return stanza(y, .5, .12)
def vomito():
    """Un conato, poi il getto, poi quello che gocciola."""
    N = n(2.0); y = np.zeros(N); v = voce(.55, 74, [(0, .8), (.5, 1.25), (1, 1.6)], [(0, 0), (.3, 1), (.9, .9), (1, 0)], U, A, .85, .5); y[:len(v)] += v
    t = np.arange(N) / R; getto = rumore(N, 260, 2400, 1) * lento(N, 38, .5) * np.interp(t, [0, .42, .52, 1.05, 1.35, 2], [0, 0, 1, .8, .08, 0]); y += .55 * getto / np.abs(getto).max() * 1.6
    g = voce(.8, 96, [(0, 1.3), (1, .8)], [(0, 0), (.1, 1), (.7, .7), (1, 0)], O, U, .9, .7); y[n(.48):n(.48) + len(g)] += .6 * g; bolle(y, .5, 1.9, 60, .35); return stanza(y, .5, .12)
def sfrigola():
    """L'acido che mangia quello che trova."""
    N = n(1.3); t = np.arange(N) / R; y = .5 * rumore(N, 2600, 9000, 1) * lento(N, 50, .5) * np.interp(t, [0, .06, .5, 1.3], [0, 1, .5, 0]); bolle(y, .02, 1.1, 40, .5, 500, 2200); return y
def scoppio():
    """Una pancia che cede: prima si tende, poi pioggia."""
    N = n(2.1); y = np.zeros(N); tonfo(y, .05, 46, .7, 1.5); tonfo(y, .05, 92, .25, .9); colpo(y, .05, .45, 90, 1500, 1.6, 6); colpo(y, .05, .09, 900, 6000, 1.0); colpo(y, .12, .8, 250, 2600, .7, 4)
    for q in rg.uniform(.25, 1.5, 46): colpo(y, q, rg.uniform(.02, .06), 300, rg.uniform(1200, 3400), rg.uniform(.08, .4))
    bolle(y, .15, 1.6, 40, .3, 120, 500); return stanza(np.tanh(y * 1.2), 1.1, .25)
def capo():
    """Il ruggito dei boss: tre gole, un'ottava sotto tutte le altre."""
    a = voce(2.6, 54, [(0, .8), (.2, 1.3), (.6, 1.15), (1, .6)], [(0, 0), (.12, .8), (.35, 1), (.75, .8), (1, 0)], O, A, .6, .3); b = voce(2.6, 81, [(0, .8), (.25, 1.35), (.6, 1.2), (1, .6)], [(0, 0), (.15, .7), (.4, 1), (.8, .6), (1, 0)], U, A, .7, .35)
    c = voce(2.6, 37, [(0, 1), (.3, 1.2), (1, .7)], [(0, 0), (.2, 1), (.8, 1), (1, 0)], U, O, .4, .1); y = np.tanh((a + .7 * b + .8 * c) * 1.5); y = np.pad(y, (0, n(.3))); tonfo(y, .25, 38, 1.4, .5); return stanza(y, 2.0, .45)
def gancio():
    """La catena che corre, il ferro che entra, lo strattone."""
    N = n(1.7); y = np.zeros(N)
    for q in np.concatenate([np.linspace(.0, .32, 17), np.linspace(.62, 1.25, 20)]) + rg.normal(0, .006, 37):
        d = n(.11); i = n(max(0, q)); t = np.arange(d) / R
        for f in rg.uniform(1500, 6200, 4): y[i:i + d] += rg.uniform(.05, .16) * np.sin(2 * np.pi * f * t + rg.uniform(0, 6)) * np.exp(-t * rg.uniform(45, 110))
    t = np.arange(n(.34)) / R; y[:len(t)] += .25 * rumore(len(t), 700, 2600, 1) * (t / .34) ** 2
    tonfo(y, .36, 85, .22, 1.1); colpo(y, .36, .07, 500, 3500, 1.1); colpo(y, .39, .16, 200, 1100, .6); colpo(y, .66, .55, 120, 900, .35, 2); return stanza(y, .6, .15)
def vedova():
    """Un pianto che sale da sotto il pavimento."""
    N = n(2.9); t = np.arange(N) / R; vib = 1 + .022 * np.sin(2 * np.pi * 5.6 * t) * np.interp(t, [0, .5, 2.9], [0, 1, 1]); f = 430 * curva(N, [(0, .8), (.2, 1.2), (.45, 1.42), (.7, 1.25), (1, .75)]) * vib
    forza = curva(N, [(0, 0), (.15, .7), (.4, 1), (.75, .7), (1, 0)]) * lento(N, 8, .10); y = gola(N, f, .12, .16) + .5 * gola(N, f * .749, .2, .12) + .4 * gola(N, f * .5, .3, .1)
    y = norma(busto(bocca(y * forza, tra(U, A)))); y += .3 * norma(rumore(N, 60, 160) * forza); return stanza(y, 2.6, .8)
def pugno(lama):
    N = n(.8); y = np.zeros(N); tonfo(y, .02, 62 if not lama else 110, .3, 1.4); colpo(y, .02, .12, 150, 1600, 1.2)
    if lama: colpo(y, .0, .05, 2500, 9000, .9); [colpo(y, .03 + .02 * k, .05, 700, 2600, .5) for k in range(4)]
    else: [colpo(y, q, .012, 1400, 5200, 1.1) for q in (.05, .075, .11)]
    return stanza(np.tanh(y), .5, .14)

# --- carrellista, finto morto, bruciato (v0.91)

def gabbia(y, quando, forza, dur=.25, da=520, a=5200, modi=9):
    """Un colpo su un cesto di filo di ferro: tante note storte che si spengono in fretta."""
    i = n(quando); d = min(n(dur * 1.6), len(y) - i); t = np.arange(d) / R
    for f in rg.uniform(da, a, modi): y[i:i + d] += forza * rg.uniform(.25, 1) / modi ** .5 * np.sin(2 * np.pi * f * t + rg.uniform(0, 6)) * np.exp(-t * rg.uniform(3, 8) / dur)
    y[i:i + min(d, n(.006))] += forza * .7 * rumore(min(d, n(.006)), 900, 6000, 1)
def cigolio(y, quando, dur, hz, forza):
    """Una ruotina storta: il perno striscia, si inceppa, riparte."""
    i = n(quando); N = min(n(dur), len(y) - i); f = hz * curva(N, [(0, .82), (.25, 1.06), (.6, 1.), (1, .78)]) * lento(N, 45, .035); q = np.cumsum(f) / R
    x = np.sin(2 * np.pi * q) + .5 * np.sin(4 * np.pi * q + 1) + .28 * np.sin(6 * np.pi * q); y[i:i + N] += forza * x * np.sin(np.pi * np.arange(N) / N) ** .6 * np.clip(lento(N, 60, .4), 0, 2)
def ruota(k):
    """Un passo col carrello: la rete che balla e una ruota che si lamenta."""
    y = np.zeros(n(.62)); gabbia(y, .01, .55, .16); [gabbia(y, q, rg.uniform(.12, .3), .10, 900, 6000, 6) for q in np.sort(rg.uniform(.05, .38, 7))]; y += .16 * np.pad(rumore(n(.5), 180, 900, 1) * np.hanning(n(.5)), (0, n(.12))); cigolio(y, .07 + .05 * k, .24, (1240, 1420, 1080)[k], .10); return stanza(y, .5, .16)
def gratta():
    """Prende la mira: avanti e indietro, le ruote che raschiano il pavimento, e una gola che si carica."""
    N = n(2.1); y = np.zeros(N); t = np.arange(N) / R; y += .55 * rumore(N, 320, 2300, 1) * lento(N, 30, .4) * np.clip(np.sin(2 * np.pi * t / .92 - .3), 0, 1) ** .7 * np.interp(t, [0, .1, 1.8, 2.1], [0, 1, 1, 0])
    for q, hz in ((.05, 1180), (.52, 960), (.97, 1240), (1.44, 1000)): cigolio(y, q, .34, hz, .17); gabbia(y, q + .02, .35, .16)
    v = voce(1.7, 66, [(0, .8), (.7, 1.2), (1, 1.5)], [(0, 0), (.3, .6), (.85, 1), (1, 0)], O, E, .8, .4); y[n(.3):n(.3) + len(v)] += .5 * v; return stanza(y, .9, .26)
def carica():
    """Parte: un ruggito, e il carrello che fa sempre piu rumore."""
    N = n(1.9); y = np.zeros(N); v = voce(1.3, 92, [(0, .8), (.3, 1.5), (1, 1.2)], [(0, 0), (.08, 1), (.7, .8), (1, 0)], A, O, .7, .5); y[:len(v)] += .9 * v; q = .12
    while q < 1.62: k = min(1, q / .9); gabbia(y, q, .22 + .5 * k * rg.uniform(.5, 1), .13, 600, 5600, 7); colpo(y, q, .05, 90, 420, .5 * k); q += rg.uniform(.75, 1.25) * (.115 - .06 * k)
    t = np.arange(N) / R; y += .5 * rumore(N, 140, 1100, 1) * lento(N, 40, .4) * np.interp(t, [0, .15, 1., 1.6, 1.9], [0, .2, 1, 1, 0]); return stanza(np.tanh(y * 1.1), .8, .24)
def travolge():
    """Il muso di ferro contro qualcuno: il tonfo nel petto, il cesto che suona, il fiato che esce."""
    y = np.zeros(n(1.0)); tonfo(y, .01, 68, .30, 1.7); tonfo(y, .01, 140, .12, .9); colpo(y, .01, .10, 200, 2400, 1.3); gabbia(y, .012, 1.3, .32, 380, 4200, 12); gabbia(y, .10, .5, .2)
    v = voce(.30, 118, [(0, 1.3), (1, .7)], [(0, 0), (.08, 1), (1, 0)], A, U, .3, 1.1); y[n(.03):n(.03) + len(v)] += .45 * v; return stanza(np.tanh(y), .6, .18)
def schianto():
    """Ferro contro muro, il carrello che ricade sulle ruote, le scatolette che scappano."""
    N = n(2.4); y = np.zeros(N); tonfo(y, .02, 52, .55, 1.6); tonfo(y, .02, 105, .2, 1.); colpo(y, .02, .16, 220, 5200, 1.7); [gabbia(y, .02 + .013 * k, 1.5 - .3 * k, .55, 300, 4600, 14) for k in range(3)]
    gabbia(y, .33, 1.0, .35, 360, 4200, 12); tonfo(y, .33, 80, .2, .8); gabbia(y, .47, .45, .25)
    for q in np.sort(np.concatenate([rg.uniform(.35, 1.1, 13), rg.uniform(1.0, 2.0, 8)])): gabbia(y, q, rg.uniform(.10, .34), .07, 1100, 4200, 4); colpo(y, q, .03, 150, 900, rg.uniform(.1, .35))
    cigolio(y, 1.0, .5, 880, .10); return stanza(np.tanh(y), 1.3, .30)
def presa():
    """Una mano che scatta: la stoffa che tira, e lui che si sveglia di colpo."""
    y = np.zeros(n(1.15)); colpo(y, .01, .10, 500, 5200, 1.2); tonfo(y, .03, 96, .16, 1.1); [colpo(y, q, .05, 700, 3800, rg.uniform(.2, .6)) for q in np.sort(rg.uniform(.06, .5, 9))]
    v = voce(.95, 104, [(0, .7), (.15, 1.7), (.6, 1.3), (1, .8)], [(0, 0), (.05, 1), (.6, .8), (1, 0)], E, A, .8, .8); y[n(.02):n(.02) + len(v)] += 1.1 * v; return stanza(np.tanh(y * 1.2), .6, .18)
def vampa():
    """Il pavimento prende: un soffio che si apre, poi scoppietta."""
    N = n(1.3); t = np.arange(N) / R; y = rumore(N, 70, 620, 1) * np.interp(t, [0, .05, .16, .6, 1.3], [0, .7, 1, .35, 0]) * lento(N, 22, .3) + .35 * rumore(N, 600, 3200, 1) * np.interp(t, [0, .08, .3, 1.3], [0, 1, .3, 0]) * lento(N, 34, .5)
    y = norma(y); [colpo(y, q, rg.uniform(.004, .014), 1200, 7000, rg.uniform(.15, .6)) for q in rg.uniform(.1, 1.2, 26)]; return stanza(y, .5, .12)
def brace():
    """Il Bruciato che passa: fuoco addosso e una gola che non ha piu voce."""
    N = n(2.3); t = np.arange(N) / R; y = .30 * norma(rumore(N, 90, 520, 1) * lento(N, 16, .4)) * np.interp(t, [0, .3, 1.9, 2.3], [0, 1, 1, 0]); [colpo(y, q, rg.uniform(.003, .012), 1400, 7500, rg.uniform(.12, .5)) for q in rg.uniform(.05, 2.2, 38)]
    v = voce(1.7, 71, [(0, .8), (.3, 1.25), (1, .7)], [(0, 0), (.2, .8), (.6, 1), (1, 0)], A, E, .95, 1.6); y[n(.25):n(.25) + len(v)] += .75 * v; return stanza(y, .7, .18)
def fiato():
    """Uno che dovrebbe essere morto, e invece no: dentro piano dal naso, fuori piano."""
    N = n(2.2); t = np.arange(N) / R; y = rumore(N, 700, 3000, 1) * np.exp(-((t - .55) / .26) ** 2) * .8 + rumore(N, 380, 1900, 1) * np.exp(-((t - 1.38) / .34) ** 2) + .25 * gola(N, np.full(N, 62.), .9, .2) * np.exp(-((t - 1.42) / .25) ** 2); return stanza(y, .5, .2)

if __name__ == "__main__":
    if "nuovi" in sys.argv:   # solo quelli della v0.91: rifare gli altri li cambierebbe
        for k in range(3): salva(f"morti_ruote_{k + 1}", ruota(k), -30.)
        for nome, y, media in (("gratta", gratta(), -21.), ("carica", carica(), -17.), ("travolge", travolge(), -16.), ("schianto", schianto(), -16.), ("presa", presa(), -17.), ("vampa", vampa(), -21.), ("brace", brace(), -23.), ("fiato", fiato(), -27.)): salva("morti_" + nome, y, media)
        sys.exit()
    for i, k in enumerate((1., .82)): salva(f"morti_cane_{i + 1}", cane(k), -20.)
    for nome, y, media in (("vomito", vomito(), -20.), ("acido", sfrigola(), -27.), ("scoppio", scoppio(), -15.), ("capo", capo(), -15.), ("gancio", gancio(), -19.), ("vedova", vedova(), -18.), ("pugno", pugno(False), -17.), ("mannaia", pugno(True), -17.)): salva("morti_" + nome, y, media)
