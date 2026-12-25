"""I suoni degli operatori nuovi (cane robot, lanciagranate, cassa speciale), creati da zero con gli attrezzi di suoni_morti.py e suoni_gadget.py: nessun campione esterno.
Uso: python suoni_operatori.py CARTELLA_EFFETTI   e poi   python suoni_operatori.py CARTELLA_ARMI armi   (serve ffmpeg con libvorbis)"""
from suoni_gadget import *
def servo(y, q, d, f0, f1, k=.3):
    """Un motorino che va da una nota all'altra."""
    m = n(d); i = n(q); f = np.linspace(f0, f1, m); fase = 2 * np.pi * np.cumsum(f) / R; m = min(m, len(y) - i); y[i:i + m] += k * filtra(np.sign(np.sin(fase)) + .5 * np.sin(5 * fase), 250, 4200, 1)[:m] * curva(len(f), [(0, 0), (.12, 1), (.85, 1), (1, 0)])[:m]
def bip(y, q, f, d=.07, k=.3): m = n(d); i = n(q); y[i:i + m] += k * tono(m, f, (1, .25)) * np.sin(np.pi * np.arange(m) / m) ** .5
def ferro(y, q, d, k=1., note=(620, 1130, 1870, 2790)):
    """Una lamiera colpita."""
    m = min(n(d), len(y) - n(q)); t = np.arange(m) / R; i = n(q); y[i:i + m] += k * .22 * sum(np.sin(2 * np.pi * h * rg.uniform(.97, 1.03) * t) * np.exp(-t * (9 + 5 * j) / d) for j, h in enumerate(note)); colpo(y, q, .02, 1500, 8000, .8 * k)
def accende():
    """Posato, le zampe che si aprono una dopo l'altra, tre note: e sveglio."""
    y = np.zeros(n(1.9)); tonfo(y, .0, 95, .14, 1.1); ferro(y, .01, .20, .7)
    for j, q in enumerate((.16, .26, .37, .46)): servo(y, q, .20, 170 + 25 * j, 330 + 30 * j, .20); colpo(y, q + .17, .02, 1200, 6000, .8)
    tonfo(y, .70, 120, .10, .8)
    for q, h in ((.86, 740), (.97, 990), (1.08, 1480)): bip(y, q, h, .09, .34)
    return stanza(y, .5, .12)
def zampa():
    """Un passo svelto: due zampe di gomma e un filo di motore."""
    y = np.zeros(n(.34)); 
    for q, k in ((.0, 1.), (.065, .75)): tonfo(y, q, 210, .035, .7 * k); colpo(y, q, .018, 900, 4200, .8 * k)
    servo(y, .0, .13, 260, 340, .10); return stanza(y, .25, .06)
def ringhio():
    """Un ringhio che non viene da una gola: motore e grata."""
    N = n(.75); f = 74 * curva(N, [(0, .8), (.35, 1.25), (1, .95)]); fase = 2 * np.pi * np.cumsum(f) / R; y = np.tanh(2.2 * np.sin(fase) + 1.1 * np.sin(2.01 * fase)) * (1 + .7 * np.sin(2 * np.pi * 27 * np.arange(N) / R)); y = filtra(y, 90, 1500, 1) + .25 * filtra(np.sign(np.sin(6 * fase)), 600, 3000, 1)
    y *= curva(N, [(0, 0), (.10, 1), (.55, .9), (1, 0)]) * .6; servo(y, .18, .22, 300, 620, .2); return stanza(y, .4, .1)
def morso():
    """La tenaglia si chiude, stoffa e carne sotto."""
    y = np.zeros(n(.8)); ferro(y, .0, .16, 1.2, (880, 1560, 2410, 3630)); tonfo(y, .0, 88, .12, 1.3); colpo(y, .012, .07, 300, 2600, 1.3, 5)
    for q in (.13, .23): colpo(y, q, .06, 250, 1700, .7, 4); servo(y, q, .08, 420, 300, .16)
    return stanza(np.tanh(y * 1.2), .45, .1)
def vuoto():
    """Scatta e non prende niente."""
    y = np.zeros(n(.55)); ferro(y, .0, .13, .9, (980, 1720, 2650, 3900)); m = n(.16); y[:m] += .35 * rumore(m, 700, 3600, 1) * np.sin(np.pi * np.arange(m) / m); return stanza(y, .4, .1)
def lamiera():
    y = np.zeros(n(.7)); ferro(y, .0, .30, 1.2); tonfo(y, .0, 130, .08, .8)
    for q in (.05, .09, .16): colpo(y, q, .012, 3500, 9500, .45)
    return stanza(y, .5, .12)
def spento():
    """Un corto, il motore che scende, il ferro a terra."""
    y = np.zeros(n(1.7)); colpo(y, .0, .12, 500, 9000, 1.4, 5); servo(y, .06, .62, 460, 60, .34)
    for q in (.10, .17, .29, .33): colpo(y, q, .02, 2500, 9500, .7)
    ferro(y, .46, .34, 1.3, (410, 830, 1370, 2100)); tonfo(y, .46, 72, .20, 1.3); ferro(y, .62, .2, .5); bip(y, .95, 330, .20, .16); return stanza(np.tanh(y), .6, .15)
def stordente():
    """Lo schiocco che spacca le orecchie, e poi il fischio."""
    N = n(2.6); y = np.zeros(N); colpo(y, .0, .30, 350, 9500, 2.6, 9); colpo(y, .0, .05, 2000, 11000, 2.2); tonfo(y, .0, 62, .26, 1.8); y = np.tanh(y * 1.6); t = np.arange(N) / R
    y += .13 * np.sin(2 * np.pi * 3150 * t) * curva(N, [(0, 0), (.05, 1), (.35, .7), (1, 0)]) + .05 * np.sin(2 * np.pi * 4720 * t) * curva(N, [(0, 0), (.05, 1), (.25, .4), (1, 0)]); return stanza(y, 1.4, .3)
def colpo_():
    """Un colpo da quaranta che entra nel tamburo."""
    y = np.zeros(n(.7)); tonfo(y, .0, 170, .05, .8); colpo(y, .0, .03, 500, 3500, 1.); ferro(y, .10, .12, .8, (520, 1240, 2050, 3100)); servo(y, .17, .10, 210, 260, .08)
    for q in (.24, .31): colpo(y, q, .012, 2200, 8000, .8)
    return stanza(y, .35, .08)
def scatti():
    """Due ganci che saltano e il coperchio che sale."""
    y = np.zeros(n(1.0)); ferro(y, .0, .10, 1., (740, 1490, 2600, 3900)); ferro(y, .17, .10, 1., (690, 1400, 2480, 3700)); m = n(.42); i = n(.34); y[i:i + m] += .28 * rumore(m, 300, 2200, 1) * np.sin(np.pi * np.arange(m) / m); tonfo(y, .74, 105, .12, .9); return stanza(y, .5, .12)
def ricarica():
    """Colpi che entrano in fila, e una nota che apre."""
    y = np.zeros(n(1.7))
    for j in range(4): q = .12 * j; ferro(y, q, .08, .7, (600 + 60 * j, 1300, 2200, 3300)); tonfo(y, q, 150 + 12 * j, .05, .7)
    for q, h in ((.56, 587), (.66, 880), (.76, 1175)): m = n(.85); i = n(q); m = min(m, len(y) - i); y[i:i + m] += .16 * tono(m, h, (1, .4, .15)) * np.exp(-3.4 * np.arange(m) / R / .85)
    return stanza(y, 1.0, .22)
def sparisce():
    """Stoffa tirata, e l'aria che si richiude: non resta nessuno."""
    y = np.zeros(n(1.3)); m = n(.55); y[:m] += .50 * rumore(m, 260, 2600, 1) * curva(m, [(0, 0), (.55, 1), (.80, .7), (1, 0)]) ** 1.5
    for q in (.05, .14, .24): colpo(y, q, .05, 500, 3200, .35, 4)
    m = n(.5); i = n(.42); f = np.linspace(210, 48, m); y[i:i + m] += .55 * np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-5 * np.arange(m) / m); return stanza(y, .9, .24)
def riappare():
    """Lo stesso fiato al contrario, e una lama che esce."""
    y = np.zeros(n(.95)); m = n(.26); y[:m] += .42 * rumore(m, 400, 3200, 1) * (np.arange(m) / m) ** 2; colpo(y, .25, .05, 300, 2600, .9, 5); tonfo(y, .25, 110, .08, .7); ferro(y, .29, .26, .5, (2350, 3480, 4900, 6800)); return stanza(y, .6, .16)
def ordine():
    """La radio si apre, due note secche, si chiude."""
    y = np.zeros(n(.95)); colpo(y, .0, .018, 1500, 6000, 1.); m = n(.46); i = n(.02); y[i:i + m] += .07 * rumore(m, 700, 3200, 1)
    for q, h, d in ((.09, 784, .09), (.21, 1175, .17)): bip(y, q, h, d, .42)
    colpo(y, .49, .03, 1200, 5000, 1.1); return filtra(stanza(y, .35, .08), 260, 5200, 1)
def tubo(k=1.):
    """Il lanciagranate: un tonfo cavo, non uno sparo."""
    N = n(.95); y = np.zeros(N); f = 150 * k * curva(N, [(0, 1.5), (.06, .85), (1, .6)]); fase = 2 * np.pi * np.cumsum(f) / R; t = np.arange(N) / R; y += 1.3 * np.sin(fase) * np.exp(-t * 15); tonfo(y, .0, 60, .16, 1.5); colpo(y, .0, .07, 220, 2400, 1.7, 6); colpo(y, .0, .015, 1500, 6500, .9)
    m = n(.35); y[n(.03):n(.03) + m] += .30 * rumore(m, 350, 1900, 1) * np.exp(-7 * np.arange(m) / m); colpo(y, .21, .016, 1800, 6500, .4); return stanza(np.tanh(y * 1.35), .8, .2)
def lontano(): return filtra(tubo(.92), 40, 520, 1)
def coda(luce, lunga): y = np.zeros(n(lunga)); tonfo(y, .0, 60, .3, .5); colpo(y, .0, .5 * lunga, 120, luce, .5, 5); return stanza(filtra(y, 60, luce, 1), lunga, .9)

if __name__ == "__main__":
    if len(sys.argv) > 2:
        voci = [("sparo_lancia_1", tubo(), -15.), ("sparo_lancia_2", tubo(1.07), -15.), ("sparo_lancia_lontano", lontano(), -22.)] + [("coda_lancia_" + l, coda(h, d), -27.) for l, h, d in (("strada", 1300, 1.3), ("capannone", 1700, 1.9), ("uffici", 2200, .9), ("sala", 1900, 1.5), ("monte", 1000, 2.0))]
    else: voci = [("op_" + a, y, k) for a, y, k in (("accende", accende(), -20.), ("zampa", zampa(), -25.), ("ringhio", ringhio(), -21.), ("morso", morso(), -17.), ("vuoto", vuoto(), -20.), ("lamiera", lamiera(), -20.), ("spento", spento(), -19.), ("stordente", stordente(), -14.), ("colpo", colpo_(), -21.), ("cassa", cassa(), -17.), ("scatti", scatti(), -20.), ("ricarica", ricarica(), -19.), ("sparisce", sparisce(), -20.), ("riappare", riappare(), -20.), ("ordine", ordine(), -20.))]
    for nome, y, media in voci: salva(nome, y, media)
