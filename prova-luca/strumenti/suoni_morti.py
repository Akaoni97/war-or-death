"""Voci e mestieri dei morti nuovi (v0.71), create da zero con la gola finta di suoni_zombie.py: nessun campione esterno.
Uso: python suoni_morti.py CARTELLA_USCITA   (serve ffmpeg con libvorbis)"""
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

if __name__ == "__main__":
    for i, k in enumerate((1., .82)): salva(f"morti_cane_{i + 1}", cane(k), -20.)
    for nome, y, media in (("vomito", vomito(), -20.), ("acido", sfrigola(), -27.), ("scoppio", scoppio(), -15.), ("capo", capo(), -15.), ("gancio", gancio(), -19.), ("vedova", vedova(), -18.), ("pugno", pugno(False), -17.), ("mannaia", pugno(True), -17.)): salva("morti_" + nome, y, media)
